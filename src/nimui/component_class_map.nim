## Generated map: XML tag name (lowercase, dashes removed) -> component constructor.

import ./containers/dialogs/collapsible_dialog
import ./containers/dialogs/dialog
import ./components/decorator
import std/tables
import ./core/component
import ./components/animation_player
import ./components/atlas_player
import ./components/button
import ./components/calendar
import ./components/canvas
import ./components/check_box
import ./components/color_picker
import ./components/column
import ./components/drop_down
import ./components/horizontal_progress
import ./components/horizontal_range
import ./components/horizontal_rule
import ./components/horizontal_scroll
import ./components/horizontal_slider
import ./components/icon_link
import ./components/image
import ./components/label
import ./components/link
import ./components/month_stepper
import ./containers/windows/window
import ./containers/windows/window_list
import ./containers/windows/window_title
import ./containers/windows/window_footer
import ./containers/menus/menu
import ./containers/menus/menu_bar
import ./containers/menus/menu_item
import ./containers/menus/menu_check_box
import ./containers/menus/menu_option_box
import ./containers/menus/menu_separator
import ./components/number_stepper
import ./components/option_box
import ./components/option_stepper
import ./components/progress
import ./components/range
import ./components/rule
import ./components/scroll
import ./components/section_header
import ./components/slider
import ./components/spacer
import ./components/spinner
import ./components/stepper
import ./components/switch
import ./components/tab_bar
import ./components/text_area
import ./components/text_field
import ./components/toggle
import ./components/vertical_progress
import ./components/vertical_range
import ./components/vertical_rule
import ./components/vertical_scroll
import ./components/vertical_slider
import ./containers/absolute
import ./containers/accordion
import ./containers/box
import ./containers/button_bar
import ./containers/calendar_view
import ./containers/card
import ./containers/collapsible
import ./containers/continuous_hbox
import ./containers/footer
import ./containers/form
import ./containers/frame
import ./containers/grid
import ./containers/properties/property
import ./containers/properties/property_group
import ./containers/properties/property_grid
import ./components/pickers/month_picker
import ./components/pickers/menu_item_picker
import ./components/pickers/list_item_picker
import ./components/pickers/item_picker
import ./components/popups/color_picker_popup
import ./containers/group
import ./containers/hbox
import ./containers/header
import ./containers/horizontal_button_bar
import ./containers/horizontal_splitter
import ./containers/list_view
import ./containers/panel
import ./containers/scroll_view
import ./containers/side_bar
import ./containers/splitter
import ./containers/stack
import ./containers/tab_view
import ./containers/table_view
import ./containers/tree_view
import ./containers/tree_view_node
import ./containers/vbox
import ./containers/vertical_button_bar
import ./containers/vertical_splitter

let xmlTagConstructors*: Table[string, proc(): Component {.nimcall.}] = {
  "decorator": proc(): Component {.nimcall.} = Component(newDecorator()),
  "dialog": proc(): Component {.nimcall.} = Component(newDialog()),
  "collapsibledialog": proc(): Component {.nimcall.} = Component(newCollapsibleDialog()),
  "window": proc(): Component {.nimcall.} = newWindow(),
  "windowlist": proc(): Component {.nimcall.} = newWindowList(),
  "window-list": proc(): Component {.nimcall.} = newWindowList(),
  "windowtitle": proc(): Component {.nimcall.} = newWindowTitle(),
  "window-title": proc(): Component {.nimcall.} = newWindowTitle(),
  "windowfooter": proc(): Component {.nimcall.} = newWindowFooter(),
  "window-footer": proc(): Component {.nimcall.} = newWindowFooter(),
  "menubar": proc(): Component {.nimcall.} = newMenuBar(),
  "menu-bar": proc(): Component {.nimcall.} = newMenuBar(),
  "menu": proc(): Component {.nimcall.} = newMenu(),
  "menuitem": proc(): Component {.nimcall.} = newMenuItem(),
  "menu-item": proc(): Component {.nimcall.} = newMenuItem(),
  "menuseparator": proc(): Component {.nimcall.} = newMenuSeparator(),
  "menu-separator": proc(): Component {.nimcall.} = newMenuSeparator(),
  "menucheckbox": proc(): Component {.nimcall.} = newMenuCheckBox(),
  "menu-checkbox": proc(): Component {.nimcall.} = newMenuCheckBox(),
  "menuoptionbox": proc(): Component {.nimcall.} = newMenuOptionBox(),
  "menu-optionbox": proc(): Component {.nimcall.} = newMenuOptionBox(),
  "absolute": (proc(): Component {.nimcall.} = Component(newAbsolute())),
  "accordion": (proc(): Component {.nimcall.} = Component(newAccordion())),
  "animationplayer": (proc(): Component {.nimcall.} = Component(newAnimationPlayer())),
  "atlasplayer": (proc(): Component {.nimcall.} = Component(newAtlasPlayer())),
  "box": (proc(): Component {.nimcall.} = Component(newBox())),
  "button": (proc(): Component {.nimcall.} = Component(newButton())),
  "buttonbar": (proc(): Component {.nimcall.} = Component(newHorizontalButtonBar())),
  "calendar": (proc(): Component {.nimcall.} = Component(newCalendar())),
  "calendarview": (proc(): Component {.nimcall.} = Component(newCalendarView())),
  "canvas": (proc(): Component {.nimcall.} = Component(newCanvas())),
  "card": (proc(): Component {.nimcall.} = Component(newCard())),
  "checkbox": (proc(): Component {.nimcall.} = Component(newCheckBox())),
  "collapsible": (proc(): Component {.nimcall.} = Component(newCollapsible())),
  "colorpicker": (proc(): Component {.nimcall.} = Component(newColorPicker())),
  "column": (proc(): Component {.nimcall.} = Component(newColumn())),
  "continuoushbox": (proc(): Component {.nimcall.} = Component(newContinuousHBox())),
  "itempicker": (proc(): Component {.nimcall.} = Component(newItemPicker())),
  "menuitempicker": (proc(): Component {.nimcall.} = Component(newMenuItemPicker())),
  "monthpicker": (proc(): Component {.nimcall.} = Component(newMonthPicker())),
  "propertygrid": (proc(): Component {.nimcall.} = Component(newPropertyGrid())),
  "propertygroup": (proc(): Component {.nimcall.} = Component(newPropertyGroup())),
  "property": (proc(): Component {.nimcall.} = Component(newProperty())),
  "listitempicker": (proc(): Component {.nimcall.} = Component(newListItemPicker())),
  "dropdown": (proc(): Component {.nimcall.} = Component(newDropDown())),
  "colorpickerpopup": (proc(): Component {.nimcall.} = Component(newColorPickerPopup())),
  "footer": (proc(): Component {.nimcall.} = Component(newFooter())),
  "form": (proc(): Component {.nimcall.} = Component(newForm())),
  "frame": (proc(): Component {.nimcall.} = Component(newFrame())),
  "grid": (proc(): Component {.nimcall.} = Component(newGrid())),
  "vgrid": (proc(): Component {.nimcall.} = Component(newGrid())),
  "hgrid": (proc(): Component {.nimcall.} = Component(newHGrid())),
  "group": (proc(): Component {.nimcall.} = Component(newGroup())),
  "hbox": (proc(): Component {.nimcall.} = Component(newHBox())),
  "header": (proc(): Component {.nimcall.} = Component(newHeader())),
  "horizontalbuttonbar": (proc(): Component {.nimcall.} = Component(newHorizontalButtonBar())),
  "horizontalprogress": (proc(): Component {.nimcall.} = Component(newHorizontalProgress())),
  "horizontalrange": (proc(): Component {.nimcall.} = Component(newHorizontalRange())),
  "horizontalrule": (proc(): Component {.nimcall.} = Component(newHorizontalRule())),
  "horizontalscroll": (proc(): Component {.nimcall.} = Component(newHorizontalScroll())),
  "horizontalslider": (proc(): Component {.nimcall.} = Component(newHorizontalSlider())),
  "horizontalsplitter": (proc(): Component {.nimcall.} = Component(newHorizontalSplitter())),
  "hrule": (proc(): Component {.nimcall.} = Component(newHorizontalRule())),
  "iconlink": (proc(): Component {.nimcall.} = Component(newIconLink())),
  "image": (proc(): Component {.nimcall.} = Component(newImage())),
  "label": (proc(): Component {.nimcall.} = Component(newLabel())),
  "link": (proc(): Component {.nimcall.} = Component(newLink())),
  "listview": (proc(): Component {.nimcall.} = Component(newListView())),
  "monthstepper": (proc(): Component {.nimcall.} = Component(newMonthStepper())),
  "node": (proc(): Component {.nimcall.} = Component(newTreeViewNode())),
  "numberstepper": (proc(): Component {.nimcall.} = Component(newNumberStepper())),
  "optionbox": (proc(): Component {.nimcall.} = Component(newOptionBox())),
  "optionstepper": (proc(): Component {.nimcall.} = Component(newOptionStepper())),
  "panel": (proc(): Component {.nimcall.} = Component(newPanel())),
  "panelfooter": (proc(): Component {.nimcall.} = Component(newPanelFooter())),
  "panelheader": (proc(): Component {.nimcall.} = Component(newPanelHeader())),
  "progress": (proc(): Component {.nimcall.} = Component(newHorizontalProgress())),
  "range": (proc(): Component {.nimcall.} = Component(newHorizontalRange())),
  "rule": (proc(): Component {.nimcall.} = Component(newHorizontalRule())),
  "scroll": (proc(): Component {.nimcall.} = Component(newHorizontalScroll())),
  "scrollview": (proc(): Component {.nimcall.} = Component(newScrollView())),
  "sectionheader": (proc(): Component {.nimcall.} = Component(newSectionHeader())),
  "sidebar": (proc(): Component {.nimcall.} = Component(newSideBar())),
  "sizergripper": (proc(): Component {.nimcall.} = Component(newSizerGripper())),
  "slider": (proc(): Component {.nimcall.} = Component(newHorizontalSlider())),
  "spacer": (proc(): Component {.nimcall.} = Component(newSpacer())),
  "spinner": (proc(): Component {.nimcall.} = Component(newSpinner())),
  "splitter": (proc(): Component {.nimcall.} = Component(newSplitter())),
  "stack": (proc(): Component {.nimcall.} = Component(newStack())),
  "stepper": (proc(): Component {.nimcall.} = Component(newStepper())),
  "switch": (proc(): Component {.nimcall.} = Component(newSwitch())),
  "tabbar": (proc(): Component {.nimcall.} = Component(newTabBar())),
  "tableview": (proc(): Component {.nimcall.} = Component(newTableView())),
  "tabview": (proc(): Component {.nimcall.} = Component(newTabView())),
  "textarea": (proc(): Component {.nimcall.} = Component(newTextArea())),
  "textfield": (proc(): Component {.nimcall.} = Component(newTextField())),
  "toggle": (proc(): Component {.nimcall.} = Component(newToggle())),
  "treeview": (proc(): Component {.nimcall.} = Component(newTreeView())),
  "treeviewnode": (proc(): Component {.nimcall.} = Component(newTreeViewNode())),
  "vbox": (proc(): Component {.nimcall.} = Component(newVBox())),
  "verticalbuttonbar": (proc(): Component {.nimcall.} = Component(newVerticalButtonBar())),
  "verticalprogress": (proc(): Component {.nimcall.} = Component(newVerticalProgress())),
  "verticalrange": (proc(): Component {.nimcall.} = Component(newVerticalRange())),
  "verticalrule": (proc(): Component {.nimcall.} = Component(newVerticalRule())),
  "verticalscroll": (proc(): Component {.nimcall.} = Component(newVerticalScroll())),
  "verticalslider": (proc(): Component {.nimcall.} = Component(newVerticalSlider())),
  "verticalsplitter": (proc(): Component {.nimcall.} = Component(newVerticalSplitter())),
  "vrule": (proc(): Component {.nimcall.} = Component(newVerticalRule()))
}.toTable
