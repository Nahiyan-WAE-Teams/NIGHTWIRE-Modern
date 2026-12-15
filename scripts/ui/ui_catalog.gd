class_name NightwireUICatalog
extends RefCounted
## Replaceable UI catalogue. Screens consume IDs and metadata; artwork files can be swapped later.

const BRAND_ASSETS := {
	"title_background": "res://assets/placeholders/title_background.svg",
	"studio_logo": "res://assets/placeholders/wae_studio_logo.svg",
	"profile_background": "res://assets/placeholders/profile_background.svg",
	"avatar_fallback": "res://assets/placeholders/avatar_placeholder.svg",
	"frame_fallback": "res://assets/placeholders/frame_placeholder.svg"
}
const AVATARS := [
	{"id":"avatar_01","name":"Default","asset":"res://assets/placeholders/avatar_placeholder.svg","owned":true,"is_new":false,"price":0},
	{"id":"avatar_02","name":"Noir","asset":"res://assets/placeholders/avatar_placeholder.svg","owned":true,"is_new":false,"price":0},
	{"id":"avatar_03","name":"Signal","asset":"res://assets/placeholders/avatar_placeholder.svg","owned":false,"is_new":true,"price":10},
	{"id":"avatar_04","name":"Echo","asset":"res://assets/placeholders/avatar_placeholder.svg","owned":false,"is_new":false,"price":15},
	{"id":"avatar_05","name":"Static","asset":"res://assets/placeholders/avatar_placeholder.svg","owned":false,"is_new":false,"price":15},
	{"id":"avatar_06","name":"Ghost","asset":"res://assets/placeholders/avatar_placeholder.svg","owned":false,"is_new":false,"price":20},
	{"id":"avatar_07","name":"Afterglow","asset":"res://assets/placeholders/avatar_placeholder.svg","owned":false,"is_new":false,"price":20},
	{"id":"avatar_08","name":"Nightfall","asset":"res://assets/placeholders/avatar_placeholder.svg","owned":false,"is_new":false,"price":25},
	{"id":"avatar_09","name":"Unknown","asset":"res://assets/placeholders/avatar_placeholder.svg","owned":false,"is_new":false,"price":25}
]
const FRAMES := [
	{"id":"frame_01","name":"Silver","asset":"res://assets/placeholders/frame_placeholder.svg","owned":true,"is_new":false,"price":0},
	{"id":"frame_02","name":"Violet","asset":"res://assets/placeholders/frame_placeholder.svg","owned":false,"is_new":true,"price":8},
	{"id":"frame_03","name":"Signal","asset":"res://assets/placeholders/frame_placeholder.svg","owned":false,"is_new":false,"price":10},
	{"id":"frame_04","name":"Ember","asset":"res://assets/placeholders/frame_placeholder.svg","owned":false,"is_new":false,"price":12},
	{"id":"frame_05","name":"Chrome","asset":"res://assets/placeholders/frame_placeholder.svg","owned":false,"is_new":false,"price":15},
	{"id":"frame_06","name":"Midnight","asset":"res://assets/placeholders/frame_placeholder.svg","owned":false,"is_new":false,"price":18}
]
const BACKGROUNDS := [
	{"id":"background_01","name":"Forest","asset":"res://assets/placeholders/profile_background.svg","owned":true,"is_new":false,"price":0},
	{"id":"background_02","name":"Lanterns","asset":"res://assets/placeholders/profile_background.svg","owned":false,"is_new":true,"price":8},
	{"id":"background_03","name":"City","asset":"res://assets/placeholders/profile_background.svg","owned":false,"is_new":false,"price":10},
	{"id":"background_04","name":"Flowers","asset":"res://assets/placeholders/profile_background.svg","owned":false,"is_new":false,"price":12},
	{"id":"background_05","name":"Rain","asset":"res://assets/placeholders/profile_background.svg","owned":false,"is_new":false,"price":15},
	{"id":"background_06","name":"Blue Hour","asset":"res://assets/placeholders/profile_background.svg","owned":false,"is_new":false,"price":18}
]
## Feature visibility is episode-driven. "excluded" means no UI entry point is rendered.
## "included_locked" is also hidden by default; a visible locked tile is an explicit screen-design choice.
const FEATURE_DEFINITIONS := {
	"puzzle": {"screen":"puzzle","navigation":"Puzzle","default_state":"excluded"},
	"webfox": {"screen":"webfox","app_id":"browser","default_state":"excluded"},
	"map": {"screen":"map","app_id":"map","default_state":"excluded"},
	"gallery": {"screen":"gallery","app_id":"gallery","default_state":"excluded"},
	"stories": {"screen":"story","default_state":"excluded"},
	"achievements": {"screen":"achievements","default_state":"excluded"},
	"media_folders": {"screen":"media_folder","default_state":"excluded"},
	"character_profiles": {"screen":"character_profile","default_state":"excluded"},
	"calls": {"screen":"call","app_id":"phone","default_state":"excluded"}
}
const APPS := [
	{"id":"map","feature_id":"map","name":"Map","icon":"⌖","is_new":false},
	{"id":"browser","feature_id":"webfox","name":"WebFox","icon":"◎","is_new":false},
	{"id":"phone","feature_id":"calls","name":"Call","icon":"☎","is_new":false},
	{"id":"gallery","feature_id":"gallery","name":"Gallery","icon":"▣","is_new":true},
	{"id":"shop","name":"Gems","icon":"◆","always_available":true,"is_new":false}
]
const SHOP_OFFERS := [
	{"id":"gems_10","gems":"10","coins":"+ 20 coins","price":"৳120","extra":""},
	{"id":"gems_22","gems":"22","coins":"+ 40 coins","price":"৳250","extra":""},
	{"id":"gems_60","gems":"60","coins":"+ 100 coins","price":"৳650","extra":"20% EXTRA"},
	{"id":"gems_125","gems":"125","coins":"+ 200 coins","price":"৳1,300","extra":"25% EXTRA"},
	{"id":"gems_260","gems":"260","coins":"+ 400 coins","price":"৳2,500","extra":""},
	{"id":"gems_675","gems":"675","coins":"+ 1,000 coins","price":"৳6,400","extra":"35% EXTRA"},
	{"id":"gems_1500","gems":"1,500","coins":"+ 2,000 coins","price":"৳13,000","extra":"50% EXTRA"}
]

static func get_items(category: String) -> Array:
	match category:
		"AVATAR": return AVATARS.duplicate(true)
		"FRAME": return FRAMES.duplicate(true)
		"BACKGROUND": return BACKGROUNDS.duplicate(true)
		"APPS": return APPS.duplicate(true)
		"SHOP": return SHOP_OFFERS.duplicate(true)
		_: return []
