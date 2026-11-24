from pathlib import Path
import pytest

from pytatr.task import Task, TaskStatus, write_task_to_file
from pytatr.task import TaskID

@pytest.fixture(scope="session")
def tasks_dir(tmp_path_factory: pytest.TempPathFactory) -> Path:
    return tmp_path_factory.mktemp(".tasks")

def make_task(tasks_dir: Path, title: str, priority: int, tags: list[str], depends: list[str]) -> Task:

    task_id = TaskID.generate()
    task_path = tasks_dir / task_id
    task_path.mkdir(parents=True)
    task: Task = Task(task_file=task_path / "TASK.md",
                      task_id=task_id,
                      status=TaskStatus.OPEN,
                      priority=priority,
                      tags=tags,
                      depends=depends,
                      header=title,
                      body="",
                      )
    write_task_to_file(task)
    return task

def config_file(tasks_dir: Path, allowed_tags: list[str]):
    pass

def run_tatr(*argv):
    # sets sys.argv, chdirs into tmp_tmp, calls cli() and returns (rc, stdout, stderr) using capsys (whatever that is)
    pass
