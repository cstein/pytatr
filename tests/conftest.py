from pathlib import Path

def tasks_dir(tmp_path: Path):
    pass

def make_task(tasks_dir: Path, title: str, args: list[str], priority: int, depends: list[str]):
    pass

def config_file(tasks_dir: Path, allowed_tags: list[str]):
    pass

def run_tatr(*argv):
    # sets sys.argv, chdirs into tmp_tmp, calls cli() and returns (rc, stdout, stderr) using capsys (whatever that is)
    pass
