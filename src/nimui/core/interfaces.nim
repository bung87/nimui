## Foundation interfaces and abstract contracts for components, layouts, containers, and scrollers.

import ../core/component_base
import ../data/data_source
import ../util/variant
import ../constants/scroll_mode

type
  IClonable* = ref object of RootObj
  
  IActionInputSource* = ref object of RootObj
  
  IValidating* = ref object of RootObj
    depth*: int
    id*: string

  IComponentContainer* = ref object of RootObj

  IDirectionalComponent* = ref object of RootObj

  ICompositeInteractiveComponent* = ref object of RootObj

  IDataComponent* = ref object of RootObj
    dataSource*: DataSource[Variant]

  IValueComponent* = ref object of RootObj
    value*: Variant

  IFocusable* = ref object of RootObj
    focus*: bool
    allowFocus*: bool
    autoFocus*: bool
    disabled*: bool

  IFocusApplicator* = ref object of RootObj
    enabled*: bool

  IScroller* = ref object of RootObj
    isScrollableHorizontally*: bool
    isScrollableVertically*: bool
    isScrollable*: bool
    vscrollPos*: float
    hscrollPos*: float
    virtual*: bool
    scrollMode*: ScrollMode

  ILayout* = ref object of RootObj

# Polymorphic Base Methods
method cloneComponent*(self: IClonable): Component {.base.} = nil
method postCloneComponent*(self: IClonable, c: Component) {.base.} = discard

method start*(self: IActionInputSource) {.base.} = discard

method validateComponent*(self: IValidating, nextFrame: bool = true) {.base.} = discard
method updateComponentDisplay*(self: IValidating) {.base.} = discard
method isComponentOffscreen*(self: IValidating): bool {.base.} = false

method addComponent*(self: IComponentContainer, child: Component): Component {.base.} = child
method removeComponent*(self: IComponentContainer, child: Component, dispose: bool = true, invalidate: bool = true): Component {.base.} = child
method containsComponent*(self: IComponentContainer, child: Component): bool {.base.} = false

method apply*(self: IFocusApplicator, target: Component) {.base.} = discard
method unapply*(self: IFocusApplicator, target: Component) {.base.} = discard

method ensureVisible*(self: IScroller, component: Component) {.base.} = discard
method findHorizontalScrollbar*(self: IScroller): Component {.base.} = nil
method findVerticalScrollbar*(self: IScroller): Component {.base.} = nil
