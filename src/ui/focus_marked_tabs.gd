class_name FocusMarkedTabs
extends TabContainer


func _ready() -> void:
	get_tab_bar().focus_entered.connect(_refresh)
	get_tab_bar().focus_exited.connect(_refresh)
	tab_changed.connect(_refresh.unbind(1))
	_refresh()


func _refresh() -> void:
	for i in get_tab_count():
		set_tab_title(i, FocusMarkedButton.marked(get_tab_control(i).name, i == current_tab and get_tab_bar().has_focus()))
