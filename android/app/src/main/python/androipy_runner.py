"""Runtime helpers for the embedded AndroiPy CPython interpreter."""

import code
import contextlib
import io
import json
import os
import runpy
import sys
import threading
import traceback

_LOCK = threading.RLock()
_CONSOLES = {}
_RUNS = {}
_RUNS_LOCK = threading.RLock()


class _CallbackWriter:
    """Write Python output to the native session callback as it is produced."""

    def __init__(self, callback, kind):
        self.callback = callback
        self.kind = kind

    def write(self, text):
        text = str(text)
        if text:
            try:
                self.callback.onOutput(self.kind, text)
            except Exception:
                # A detached Flutter view must not break the user's Python code.
                pass
        return len(text)

    def flush(self):
        pass

    def isatty(self):
        return False

    @property
    def encoding(self):
        return "utf-8"


def health_check():
    return "CPython " + sys.version.split()[0]


def _result(stdout="", stderr="", more=False):
    return json.dumps({"stdout": stdout, "stderr": stderr, "more": more})


def _normalize_args(args):
    """Decode host-supplied JSON arguments without depending on Java proxies."""
    if args is None:
        return []
    if isinstance(args, str):
        args = json.loads(args)
    if not isinstance(args, (list, tuple)):
        raise TypeError("Python arguments must be a JSON array")
    return [str(arg) for arg in args]


def _normalize_env(env):
    """Decode host-supplied environment variables from a JSON object."""
    if env is None:
        return {}
    if isinstance(env, str):
        env = json.loads(env)
    if not isinstance(env, dict):
        raise TypeError("Python environment must be a JSON object")
    return {str(key): str(value) for key, value in env.items()}


def _run(cwd, argv, action, output=None, cancel_event=None):
    """Run code while restoring process-global Python state afterwards."""
    out = io.StringIO() if output is None else _CallbackWriter(output, "out")
    err = io.StringIO() if output is None else _CallbackWriter(output, "err")
    with _LOCK:
        old_cwd = os.getcwd()
        old_argv = sys.argv
        old_path = list(sys.path)
        try:
            if cwd and os.path.isdir(cwd):
                os.chdir(cwd)
                sys.path.insert(0, cwd)
            sys.argv = list(argv)
            with contextlib.redirect_stdout(out), contextlib.redirect_stderr(err):
                try:
                    action()
                except SystemExit as exc:
                    if exc.code not in (None, 0):
                        print("Python exited with status:", exc.code, file=sys.stderr)
                except BaseException:
                    if cancel_event is None or not cancel_event.is_set():
                        traceback.print_exc()
                finally:
                    out.flush()
                    err.flush()
        finally:
            sys.argv = old_argv
            sys.path[:] = old_path
            os.chdir(old_cwd)
    if output is None:
        return _result(out.getvalue(), err.getvalue())
    return _result()


def run_file(path, args=None, cwd=None):
    args = _normalize_args(args)
    absolute_path = os.path.abspath(path)

    def action():
        sys.path.insert(0, os.path.dirname(absolute_path))
        runpy.run_path(absolute_path, run_name="__main__")

    return _run(cwd, [path] + args, action)


def run_file_background(session_id, path, args=None, cwd=None, output=None, env=None):
    """Start a Python file on a daemon thread and stream its output to Android."""
    if output is None:
        raise ValueError("A native output callback is required")

    session_id = str(session_id)
    args = _normalize_args(args)
    environment = _normalize_env(env)
    absolute_path = os.path.abspath(path)
    cancel_event = threading.Event()
    with _RUNS_LOCK:
        existing = _RUNS.get(session_id)
        if existing is not None and not existing.is_set():
            raise RuntimeError("This Python session is already running")
        _RUNS[session_id] = cancel_event

    def action():
        sys.path.insert(0, os.path.dirname(absolute_path))
        runpy.run_path(absolute_path, run_name="__main__")

    def run():
        previous_trace = sys.gettrace()

        def check_cancel(frame, event, arg):
            if event == "line" and cancel_event.is_set():
                raise KeyboardInterrupt("AndroiPy stop requested")
            return check_cancel

        old_env = {key: os.environ.get(key) for key in environment}
        try:
            os.environ.update(environment)
            sys.settrace(check_cancel)
            _run(cwd, [path] + args, action, output, cancel_event)
        finally:
            sys.settrace(previous_trace)
            for key, value in old_env.items():
                if value is None:
                    os.environ.pop(key, None)
                else:
                    os.environ[key] = value
            with _RUNS_LOCK:
                if _RUNS.get(session_id) is cancel_event:
                    _RUNS.pop(session_id, None)
            try:
                output.onOutput("done", "")
            except Exception:
                pass

    thread = threading.Thread(
        target=run,
        name="androipy-script-" + session_id,
        daemon=True,
    )
    thread.start()
    return _result()


def stop_background(session_id):
    """Request cooperative cancellation of a background Python script."""
    with _RUNS_LOCK:
        event = _RUNS.get(str(session_id))
    if event is not None:
        event.set()
    return _result()


def run_code(source, cwd=None):
    return _run(cwd, ["-c"], lambda: exec(compile(source, "<string>", "exec"), {"__name__": "__main__"}))


def run_module(module_name, args=None, cwd=None):
    args = _normalize_args(args)

    def action():
        runpy.run_module(module_name, run_name="__main__", alter_sys=True)

    return _run(cwd, ["-m", module_name] + args, action)


def start_repl(session_id, cwd=None):
    with _LOCK:
        old_cwd = os.getcwd()
        try:
            if cwd and os.path.isdir(cwd):
                os.chdir(cwd)
                if cwd not in sys.path:
                    sys.path.insert(0, cwd)
            _CONSOLES[str(session_id)] = code.InteractiveConsole({"__name__": "__main__"})
        finally:
            os.chdir(old_cwd)
    return _result()


def repl_push(session_id, line):
    out = io.StringIO()
    err = io.StringIO()
    with _LOCK:
        console = _CONSOLES.get(str(session_id))
        if console is None:
            return _result(stderr="Python REPL session is not available.\n")
        with contextlib.redirect_stdout(out), contextlib.redirect_stderr(err):
            try:
                more = console.push(line)
            except BaseException:
                traceback.print_exc()
                more = False
    return _result(out.getvalue(), err.getvalue(), more)


def end_repl(session_id):
    with _LOCK:
        _CONSOLES.pop(str(session_id), None)
