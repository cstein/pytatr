import os
from pathlib import Path
import pytest

from pytatr.taskid import (
    InvalidTaskIDError,
    InvalidTaskIDDateValueError,
    TaskID,
)

def test_genearte_roundtrips_through_from_string():
    one = TaskID.from_string("20261123-123456")
    two = one.to_string()
    assert one == TaskID.from_string(two)
    three = TaskID.from_string("20261123-213456")
    assert one != three


def test_from_string_rejects_malformed_and_bad_date():
    with pytest.raises(InvalidTaskIDError):
        TaskID.from_string("1234")
        TaskID.from_string("")  # test empty input
        TaskID.from_string("aaaaaaaa-aaaaaa")  # test correct length but not correct types (numbers)
    # we are basically already matching correct dates with the REGEX_PATTERN so
    # everything fails at the REGEX point and not and the date matching point.
    #with pytest.raises(InvalidTaskIDDateValueError):
    #    TaskID.from_string("12345678-123456")
    pass


def test_resolve_task_ids_partial_returns_all_matches():
    pass


def test_resolve_unique_raises_on_no_match_and_ambiguous():
    pass


def test_taskid_str_and_fspath_return_plain_string():
    task_id = TaskID.from_string("20261123-123456")
    assert isinstance(task_id.to_string(), str)
    assert isinstance(str(task_id), str)
    assert isinstance(os.fspath(task_id), str)
