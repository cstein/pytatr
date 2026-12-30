import pytest
from pytatr.parser import build_parsers, Parsers

@pytest.fixture
def parser() -> Parsers:
    return build_parsers()


def test_create_title_before_tags_parses(parser):
    args = parser.main_parser.parse_args(["create", "fix id crash", "-t", "bug", "cli"])
    assert args.title == "fix id crash"
    assert args.tags == ["bug", "cli"]


def test_create_tags_terminated_by_double_path(parser):
    args = parser.main_parser.parse_args(["create", "-t", "bug", "cli", "--", "fix id crash"])
    assert args.title == "fix id crash"
    assert args.tags == ["bug", "cli"]


def test_set_depends_accepts_multiple_positionals():
    pass


def test_set_minus_value_needs_double_dash():
    pass


def test_set_requires_taskid():
    pass
