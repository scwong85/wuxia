class_name StartOptions
## Words after `--` on the command line, or ?name=value&other=value in the browser.


static func all() -> Dictionary[String, String]:
	var words: PackedStringArray = OS.get_cmdline_user_args()
	if OS.has_feature("web"):
		words = str(JavaScriptBridge.eval("location.search.slice(1)")).split("&", false)
	var found: Dictionary[String, String] = {}
	for word: String in words:
		found[word.get_slice("=", 0)] = word.get_slice("=", 1)
	return found
