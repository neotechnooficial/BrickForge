extends GutTest


func test_parse() -> void:
	assert_eq(BFSemver.parse("1.2.3"), PackedInt32Array([1, 2, 3]))
	assert_eq(BFSemver.parse("1.2"), PackedInt32Array([1, 2, 0]))
	for bad: String in ["", "a", "1..2", "1.2.3.4", "-1.0", "1.0-beta"]:
		assert_false(BFSemver.is_valid(bad), bad)


func test_compare_is_numeric() -> void:
	assert_eq(BFSemver.compare("1.10.0", "1.9.0"), 1)
	assert_eq(BFSemver.compare("1.0", "1.0.0"), 0)


func test_ranges() -> void:
	# [version, range, expected]
	var cases: Array[Array] = [
		["1.4.0", "^1.0", true], ["2.0.0", "^1.0", false], ["0.9.0", "^1.0", false],
		["0.3.5", "^0.3", true], ["0.4.0", "^0.3", false],
		["1.2.9", "~1.2", true], ["1.3.0", "~1.2", false],
		["3.0.0", ">=1.2", true], ["1.1.0", ">=1.2", false],
		["1.0.0", "1.0.0", true], ["1.0.1", "1.0.0", false],
		["5.0.0", "*", true], ["1.0.0", "junk", false],
	]
	for case: Array in cases:
		assert_eq(BFSemver.satisfies(str(case[0]), str(case[1])), case[2], "%s in %s" % [case[0], case[1]])
