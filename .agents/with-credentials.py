import os
import re
import sys
from pathlib import Path


USAGE = "用法\n  python3 .agents/with-credentials.py 变量名 [其他变量名 ...] -- 命令 [参数 ...]"


def read_credentials(path, names):
    credentials = {}
    with path.open(encoding="utf-8-sig") as file:
        for line in file:
            name, separator, value = line.rstrip("\n").partition("=")
            name = name.strip()
            if separator and name in names:
                credentials[name] = value
    return credentials


def main(args):
    if args in (["-h"], ["--help"]):
        print(USAGE)
        return 0

    separator = args.index("--") if "--" in args else len(args)
    names = list(dict.fromkeys(args[:separator]))
    command = args[separator + 1 :]
    if not names or not command or not command[0] or any(
        not re.fullmatch(r"[A-Za-z_][A-Za-z0-9_]*", name) for name in names
    ):
        print(USAGE, file=sys.stderr)
        return 2

    path = Path(__file__).resolve().with_name("credentials.env")
    override = os.environ.get("AGENT_CREDENTIALS_FILE")
    if override:
        path = Path(override)
        if not path.is_absolute():
            print("AGENT_CREDENTIALS_FILE 需要填写绝对路径。", file=sys.stderr)
            return 2

    try:
        credentials = read_credentials(path, set(names))
    except FileNotFoundError:
        print("找不到凭据文件。请检查路径，或参照 .agents/credentials.env.example 创建文件。", file=sys.stderr)
        return 1
    except (OSError, UnicodeError):
        print("无法读取凭据文件。请检查访问权限和 UTF-8 编码。", file=sys.stderr)
        return 1

    missing = [name for name in names if not credentials.get(name, "").strip()]
    if missing:
        print(f"请在凭据文件中填写 {', '.join(missing)}。", file=sys.stderr)
        return 1

    environment = os.environ.copy()
    environment.update(credentials)
    try:
        os.execvpe(command[0], command, environment)
    except FileNotFoundError:
        print("找不到目标命令。请检查命令名称或路径。", file=sys.stderr)
        return 127
    except (OSError, ValueError):
        print("无法启动目标命令。请检查执行权限、参数和凭据文件格式。", file=sys.stderr)
        return 126


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
