from freshguard_client.normalize import closest, normalize_defect_type, normalize_product


def test_arabic_products():
    assert normalize_product("طماطم") == "tomato"
    assert normalize_product("الطماطم") == "tomato"
    assert normalize_product("  بطاطس ") == "potato"
    assert normalize_product("فراولة") == "strawberry"


def test_case_and_whitespace():
    assert normalize_product(" Tomato ") == "tomato"


def test_unknown_passes_through_lowercased():
    assert normalize_product("Dragonfruit") == "dragonfruit"


def test_empty_is_none():
    assert normalize_product(None) is None and normalize_product("  ") is None


def test_defects():
    assert normalize_defect_type("عفن") == "mold"
    assert normalize_defect_type("فاسد") == "rotten"
    assert normalize_defect_type("متعفن") == "متعفن"  # ambiguous: passed through, not guessed
    assert normalize_defect_type("Bruised") == "bruised"


def test_closest():
    assert closest("tomatoe", ["tomato", "apple"]) == ["tomato"]
