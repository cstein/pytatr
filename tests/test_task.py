from pathlib import Path
import pytest

from pytatr.task import (
    TaskStatus,
    parse_task_file,
    read_task_from_file,
)
from pytatr.task import (
    EmptyTagsError,
    ExpectedTaskListItemNotFoundError,
    TaskBlankLineMissing,
    TaskHeaderNotFoundError,
)

from conftest import tasks_dir, make_task


def test_parse_task_file_reads_all_header_fields(tasks_dir: Path):
    task_id = "20261124-654321"
    filename = tasks_dir / task_id / "TASK.md"
    filename.parent.mkdir(parents=True)
    filename.write_text("# Header\n\n - STATUS: OPEN\n - PRIORITY: 100\n - TAGS: bug\n - DEPENDS:\n\n")
    task = parse_task_file(filename)
    assert task.status == TaskStatus.OPEN
    assert task.priority == 100
    assert task.tags == ["bug"]
    assert len(task.depends) == 0


def test_parse_task_file_raises_on_missing_header_or_blank_line(tasks_dir: Path, subtests):
    # generate a lot of bogus tasks
    task_id = "12345678-123456"
    filename = tasks_dir / task_id / "TASK.md"
    filename.parent.mkdir(parents=True)

    with subtests.test("empty file"):
        filename.write_text("")
        with pytest.raises(TaskHeaderNotFoundError):
            task = parse_task_file(filename)

    with subtests.test("missing required blank lines"):
        filename.write_text("# Hello\n- TAGS")
        with pytest.raises(TaskBlankLineMissing):
            task = parse_task_file(filename)

    with subtests.test("multiple blank lines"):
        filename.write_text("# Hello\n\n")
        with pytest.raises(ExpectedTaskListItemNotFoundError):
            task = parse_task_file(filename)


def test_write_then_parse_roundtrip_is_identical(tasks_dir: Path):
    task = make_task(tasks_dir, "hello", 1, ["bug", "feature"], [])
    file: Path = task.task_file
    success, other_task = read_task_from_file(file)
    assert success, f"could not read from {file!s}"
    if success:
        assert other_task is not None
    assert task.task_file == other_task.task_file
    assert task.task_id == other_task.task_id
    assert task.status == other_task.status
    assert task.priority == other_task.priority
    for tag, other_tag in zip(sorted(task.tags), sorted(other_task.tags), strict=True):
        assert tag == other_tag
    for depend, other_depend in zip(sorted(task.depends), sorted(other_task.depends), strict=True):
        assert depend == other_depend

    assert task.header == other_task.header
    assert task.body == other_task.body


def test_empty_tags_raises(tasks_dir: Path):
    empty_tags_in_task = make_task(tasks_dir, "hello", 1, [], [])
    file: Path = empty_tags_in_task.task_file
    with pytest.raises(EmptyTagsError):
        _, _ = read_task_from_file(file)


def test_format_json_and_multiline_contains_ids_as_string():
    pass


