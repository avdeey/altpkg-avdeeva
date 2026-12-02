from pathlib import Path
import socket
import subprocess

workdir = Path.home() / "lab05-hasher" / "debugger"
with socket.create_server(("127.0.0.1", 23455)) as listener:
    listener.settimeout(120)
    print("Listening on 127.0.0.1:23455", flush=True)
    conn, peer = listener.accept()
    listener.close()
    with conn:
        print(f"Client: {peer[0]}", flush=True)
        result = subprocess.run(
            ["hsh-run", f"--workdir={workdir}", "--mountpoints=/proc", "--", "timeout", "60",
             "gdbserver", "--once", "-", "/tmp/lab05-progression", "2", "8", "3"],
            stdin=conn, stdout=conn, check=False,
        )
        raise SystemExit(result.returncode)
