## Global registry and scrollable container hosting property groups and editors.

import std/[tables, options]
import ../../core/component
export component
import ../../containers/scroll_view
import ./property_editor

type
  EditorFactory* = proc(): PropertyEditor {.closure.}

  PropertyGrid* = ref object of ScrollView

var gRegisteredEditors = initTable[string, EditorFactory]()

# --- forward declarations (auto) ---
proc registerEditor*(editorType: string, factory: EditorFactory)
proc createEditor*(editorType: string): PropertyEditor
proc initDefaultEditors()
proc registerEditor*(editorType: string, factory: EditorFactory) =
  gRegisteredEditors[editorType] = factory

proc createEditor*(editorType: string): PropertyEditor =
  if gRegisteredEditors.hasKey(editorType):
    return gRegisteredEditors[editorType]()
  newPropertyEditorText()

proc initDefaultEditors() =
  if gRegisteredEditors.len > 0: return
  registerEditor("text", proc(): PropertyEditor = newPropertyEditorText())
  registerEditor("options", proc(): PropertyEditor = newPropertyEditorOptions())
  registerEditor("list", proc(): PropertyEditor = newPropertyEditorList())
  registerEditor("number", proc(): PropertyEditor = newPropertyEditorNumber())
  registerEditor("color", proc(): PropertyEditor = newPropertyEditorColor())
  registerEditor("boolean", proc(): PropertyEditor = newPropertyEditorBoolean())
  registerEditor("date", proc(): PropertyEditor = newPropertyEditorDate())
  registerEditor("file", proc(): PropertyEditor = newPropertyEditorFile())
  registerEditor("action", proc(): PropertyEditor = newPropertyEditorAction())
  registerEditor("toggle", proc(): PropertyEditor = newPropertyEditorToggle())

initDefaultEditors()

proc newPropertyGrid*(): PropertyGrid =
  result = PropertyGrid()
  result.setupScrollView(nil, "PropertyGrid", "ScrollView", "InteractiveComponent")
  result.percentContentWidth = 100.0
