class_name WebApp
## The browser version as an app of its own. The page keeps the browser's offer to install it and looks for new
## versions; see html/head_include in export_presets.cfg and tools/patch_worker.py.


static func _ask(question: String) -> bool:
	return OS.has_feature("web") and bool(JavaScriptBridge.eval("!!(%s)" % question, true))


## The browser can install the game when asked.
static func can_install() -> bool:
	return _ask("window.wuxiaInstall")


## Opens the browser's own question. Each offer can be used once.
static func install() -> void:
	JavaScriptBridge.eval("var offer = window.wuxiaInstall; window.wuxiaInstall = null; if (offer) { offer.prompt(); }", true)


## iPhones and iPads install only by hand, from the browser's menu.
static func installs_by_hand() -> bool:
	return _ask("(/iPhone|iPad/.test(navigator.userAgent) || navigator.platform === 'MacIntel' && navigator.maxTouchPoints > 1) && !navigator.standalone")


## A new version has been fetched and waits. It also starts by itself the next time the game is opened.
static func has_update() -> bool:
	return OS.has_feature("web") and JavaScriptBridge.pwa_needs_update()


static func update() -> void:
	JavaScriptBridge.pwa_update()


## For the title screen, where nobody plays yet. Once in each visit, so that a page can never reload without end.
static func update_unasked() -> void:
	if has_update() and _ask("!sessionStorage.getItem('wuxiaUpdated') && (sessionStorage.setItem('wuxiaUpdated', '1'), true)"):
		update()
