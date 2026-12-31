@tool
extends EditorPlugin

const PLUGIN_NAME = "Godotx Firebase"

var apple_export_plugin: AppleExportPlugin
var android_export_plugin: AndroidExportPlugin


func _enter_tree() -> void:
	apple_export_plugin = AppleExportPlugin.new()
	android_export_plugin = AndroidExportPlugin.new()

	add_export_plugin(apple_export_plugin)
	add_export_plugin(android_export_plugin)


func _exit_tree() -> void:
	if apple_export_plugin:
		remove_export_plugin(apple_export_plugin)
		apple_export_plugin = null

	if android_export_plugin:
		remove_export_plugin(android_export_plugin)
		android_export_plugin = null


# ============================================================================
# Apple Export Plugin (iOS)
# ============================================================================
class AppleExportPlugin extends EditorExportPlugin:
	func _get_name() -> String:
		return PLUGIN_NAME


	func _supports_platform(platform: EditorExportPlatform) -> bool:
		return platform is EditorExportPlatformAppleEmbedded


	func _get_export_options(platform: EditorExportPlatform) -> Array[Dictionary]:
		var options: Array[Dictionary] = []

		if platform.get_os_name() != "iOS":
			return options

		# iOS config file
		options.append({
			"option": {
				"name": "firebase/ios_config_file",
				"type": TYPE_STRING,
				"hint": PROPERTY_HINT_FILE,
				"hint_string": "*.plist"
			},
			"default_value": "res://GoogleService-Info.plist"
		})

		# Privacy-safe defaults (collection off + consent denied until the user opts in)
		options.append({
			"option": {
				"name": "firebase/privacy_safe_defaults",
				"type": TYPE_BOOL
			},
			"default_value": true
		})

		return options


	func _export_begin(features: PackedStringArray, is_debug: bool, path: String, flags: int) -> void:
		if not features.has("ios"):
			return

		# Add iOS config file
		var ios_file = get_option("firebase/ios_config_file")
		if ios_file != "" and FileAccess.file_exists(ios_file):
			print("[Firebase] Adding iOS config: " + ios_file)
			add_apple_embedded_platform_bundle_file(ios_file)

		if get_option("firebase/privacy_safe_defaults"):
			_apply_privacy_safe_defaults()


	func _apply_privacy_safe_defaults() -> void:
		# Hold analytics and crash reporting, and default every consent signal to denied until the user opts in
		var keys: PackedStringArray = [
			"FIREBASE_ANALYTICS_COLLECTION_ENABLED",
			"FirebaseCrashlyticsCollectionEnabled",
			"GOOGLE_ANALYTICS_DEFAULT_ALLOW_ANALYTICS_STORAGE",
			"GOOGLE_ANALYTICS_DEFAULT_ALLOW_AD_STORAGE",
			"GOOGLE_ANALYTICS_DEFAULT_ALLOW_AD_USER_DATA",
			"GOOGLE_ANALYTICS_DEFAULT_ALLOW_AD_PERSONALIZATION_SIGNALS"
		]

		var contents := ""
		for key in keys:
			contents += "<key>%s</key>\n<false/>\n" % key

		add_apple_embedded_platform_plist_content(contents)
		print("[Firebase] Applied privacy-safe defaults to iOS Info.plist")


# ============================================================================
# Android Export Plugin
# ============================================================================
class AndroidExportPlugin extends EditorExportPlugin:
	func _get_name() -> String:
		return PLUGIN_NAME


	func _supports_platform(platform: EditorExportPlatform) -> bool:
		return platform is EditorExportPlatformAndroid


	func _get_export_options(platform: EditorExportPlatform) -> Array[Dictionary]:
		var options: Array[Dictionary] = []

		if platform.get_os_name() != "Android":
			return options

		# Android config file
		options.append({
			"option": {
				"name": "firebase/android_config_file",
				"type": TYPE_STRING,
				"hint": PROPERTY_HINT_FILE,
				"hint_string": "*.json"
			},
			"default_value": "res://google-services.json"
		})

		# Enable Core
		options.append({
			"option": {
				"name": "firebase/enable_core",
				"type": TYPE_BOOL
			},
			"default_value": true
		})

		# Core version
		options.append({
			"option": {
				"name": "firebase/core_version",
				"type": TYPE_STRING
			},
			"default_value": "23.0.0"
		})

		# Enable Analytics
		options.append({
			"option": {
				"name": "firebase/enable_analytics",
				"type": TYPE_BOOL
			},
			"default_value": false
		})

		# Analytics version
		options.append({
			"option": {
				"name": "firebase/analytics_version",
				"type": TYPE_STRING
			},
			"default_value": "24.0.0"
		})

		# Enable Crashlytics
		options.append({
			"option": {
				"name": "firebase/enable_crashlytics",
				"type": TYPE_BOOL
			},
			"default_value": false
		})

		# Crashlytics version
		options.append({
			"option": {
				"name": "firebase/crashlytics_version",
				"type": TYPE_STRING
			},
			"default_value": "21.1.1"
		})

		# Enable Messaging
		options.append({
			"option": {
				"name": "firebase/enable_messaging",
				"type": TYPE_BOOL
			},
			"default_value": false
		})

		# Messaging version
		options.append({
			"option": {
				"name": "firebase/messaging_version",
				"type": TYPE_STRING
			},
			"default_value": "26.0.3"
		})

		# Privacy-safe defaults (collection off + consent denied until the user opts in)
		options.append({
			"option": {
				"name": "firebase/privacy_safe_defaults",
				"type": TYPE_BOOL
			},
			"default_value": true
		})

		return options


	func _get_android_dependencies(platform: EditorExportPlatform, debug: bool) -> PackedStringArray:
		var dependencies: PackedStringArray = []

		# Core
		if get_option("firebase/enable_core"):
			var version = get_option("firebase/core_version")
			dependencies.append("com.google.firebase:firebase-common:" + version)
			print("[Firebase] Adding Core dependency (v%s)" % version)

		# Analytics
		if get_option("firebase/enable_analytics"):
			var version = get_option("firebase/analytics_version")
			dependencies.append("com.google.firebase:firebase-analytics:" + version)
			print("[Firebase] Adding Analytics dependency (v%s)" % version)

		# Crashlytics
		if get_option("firebase/enable_crashlytics"):
			var version = get_option("firebase/crashlytics_version")
			dependencies.append("com.google.firebase:firebase-crashlytics:" + version)
			print("[Firebase] Adding Crashlytics dependency (v%s)" % version)

		# Messaging
		if get_option("firebase/enable_messaging"):
			var version = get_option("firebase/messaging_version")
			dependencies.append("com.google.firebase:firebase-messaging:" + version)
			print("[Firebase] Adding Messaging dependency (v%s)" % version)

		return dependencies


	func _get_android_libraries(platform: EditorExportPlatform, debug: bool) -> PackedStringArray:
		var libraries: PackedStringArray = []
		var build_type: String = "debug" if debug else "release"

		# List of modules to check (in order)
		var modules: Array[String] = []

		if get_option("firebase/enable_core"):
			modules.append("firebase_core")

		if get_option("firebase/enable_analytics"):
			modules.append("firebase_analytics")

		if get_option("firebase/enable_crashlytics"):
			modules.append("firebase_crashlytics")

		if get_option("firebase/enable_messaging"):
			modules.append("firebase_messaging")

		# Search for AARs in each module's directory
		for module in modules:
			var module_path: String = "res://android/" + module + "/"
			var aar_file_name: String = module + "." + build_type + ".aar"
			var aar_full_path: String = module_path + aar_file_name

			if FileAccess.file_exists(aar_full_path):
				# Add relative path from android/ directory
				var rel_path: String = "../android/" + module + "/" + aar_file_name
				libraries.append(rel_path)
				print("[Firebase] Adding Android library (%s): %s" % [build_type, aar_file_name])
			else:
				push_warning("[Firebase] AAR not found: " + aar_full_path)

		if libraries.is_empty():
			push_warning("[Firebase] No Android libraries found")
		else:
			print("[Firebase] Total Android libraries found: " + str(libraries.size()))

		return libraries


	func _export_begin(features: PackedStringArray, is_debug: bool, path: String, flags: int) -> void:
		if not features.has("android"):
			return

		# Selected file in export options
		var android_file: String = get_option("firebase/android_config_file")
		if android_file == "" or not FileAccess.file_exists(android_file):
			return

		var file := FileAccess.open(android_file, FileAccess.READ)
		if not file:
			push_error("[Firebase] Failed to open Android config file: " + android_file)
			return

		var content: PackedByteArray = file.get_buffer(file.get_length())
		file.close()

		# Destination within the Android template
		var dest_res_path := "res://android/build/google-services.json"
		var dest_dir_res := dest_res_path.get_base_dir()
		var dest_dir_abs := ProjectSettings.globalize_path(dest_dir_res)

		var err := DirAccess.make_dir_recursive_absolute(dest_dir_abs)
		if err != OK and err != ERR_ALREADY_EXISTS:
			push_error("[Firebase] Could not create directory for google-services.json: " + dest_dir_abs)
			return

		var out_file := FileAccess.open(dest_res_path, FileAccess.WRITE)
		if not out_file:
			push_error("[Firebase] Could not write Android config to: " + dest_res_path)
			return

		out_file.store_buffer(content)
		out_file.close()

		print("[Firebase] Copied Android config to " + dest_res_path)

	func _get_android_manifest_application_element_contents(platform: EditorExportPlatform, debug: bool) -> String:
		if not _supports_platform(platform) or not get_option("firebase/privacy_safe_defaults"):
			return ""

		var keys: PackedStringArray = []

		# Hold analytics collection and default every consent signal to denied until the user opts in
		if get_option("firebase/enable_analytics"):
			keys.append("firebase_analytics_collection_enabled")
			keys.append("google_analytics_default_allow_analytics_storage")
			keys.append("google_analytics_default_allow_ad_storage")
			keys.append("google_analytics_default_allow_ad_user_data")
			keys.append("google_analytics_default_allow_ad_personalization_signals")

		# Hold crash reporting until the user opts in
		if get_option("firebase/enable_crashlytics"):
			keys.append("firebase_crashlytics_collection_enabled")

		if keys.is_empty():
			return ""

		var contents := ""
		for key in keys:
			contents += '<meta-data android:name="%s" android:value="false" />\n' % key

		print("[Firebase] Applied privacy-safe defaults to Android manifest")
		return contents
