## Group coordinator enforcing mutually exclusive selection for toggle buttons and radio buttons.

import std/tables
import ../core/component
export component

type
  ButtonGroups* = ref object
    groups: Table[string, seq[Component]]

var gButtonGroupsInstance: ButtonGroups = nil

# --- forward declarations (auto) ---
proc instance*(): ButtonGroups
proc add*(self: ButtonGroups, groupName: string, button: Component)
proc remove*(self: ButtonGroups, groupName: string, button: Component)
proc setSelection*(self: ButtonGroups, button: Component, selected: bool, allowDeselection: bool = false)
proc instance*(): ButtonGroups =
  if gButtonGroupsInstance.isNil:
    gButtonGroupsInstance = ButtonGroups(groups: initTable[string, seq[Component]]())
  gButtonGroupsInstance

proc prune(self: ButtonGroups) =
  ## drop members of disposed views (their behaviours are gone and must not be touched)
  var empty: seq[string]
  for gname, members in self.groups.mpairs:
    var i = members.high
    while i >= 0:
      if members[i].isNil or members[i].isDisposed: members.delete(i)
      dec i
    if members.len == 0: empty.add gname
  for g in empty: self.groups.del(g)

proc add*(self: ButtonGroups, groupName: string, button: Component) =
  if groupName.len == 0 or button.isNil: return
  self.prune()
  if not self.groups.hasKey(groupName):
    self.groups[groupName] = @[]
  if button notin self.groups[groupName]:
    self.groups[groupName].add(button)

proc remove*(self: ButtonGroups, groupName: string, button: Component) =
  if not self.groups.hasKey(groupName): return
  let idx = self.groups[groupName].find(button)
  if idx != -1:
    self.groups[groupName].delete(idx)
  if self.groups[groupName].len == 0:
    self.groups.del(groupName)

proc groupOf(self: ButtonGroups, button: Component): string =
  for k, v in self.groups:
    if button in v: return k

proc isSel(b: Component): bool = b.behaviours.get("selected").toBool()

proc setSelection*(self: ButtonGroups, button: Component, selected: bool, allowDeselection: bool = false) =
  ## Haxe ButtonGroups.setSelection
  if button.isNil or button.isDisposed: return
  self.prune()
  let groupName = self.groupOf(button)
  if groupName.len == 0: return
  if not selected and not allowDeselection:
    # don't allow false if no other group member is selected
    var hasSelection = false
    for b in self.groups[groupName]:
      if b != button and b.isSel(): hasSelection = true; break
    if not hasSelection:
      button.behaviours.softSet("selected", toVariant(true))
      return
  if selected:
    for b in self.groups[groupName]:
      if b != button:
        b.behaviours.set("selected", toVariant(false))
  elif allowDeselection:
    button.behaviours.softSet("selected", toVariant(false))

proc get*(self: ButtonGroups, groupName: string): seq[Component] =
  if self.groups.hasKey(groupName): self.groups[groupName] else: @[]

proc getSelected*(self: ButtonGroups, groupName: string): Component =
  for b in self.get(groupName):
    if b.isSel(): return b

proc reset*(self: ButtonGroups, groupName: string) =
  if self.groups.hasKey(groupName): self.groups.del(groupName)
