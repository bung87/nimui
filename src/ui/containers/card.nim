## Card container providing an integrated header banner, title label, and content body.

import ./box
import ./hbox
import ./vbox
import ../components/label
import ../behaviours/behaviour
import ../behaviours/data_behaviour
import ../util/variant
export data_behaviour
export box

type
  Card* = ref object of Box
    titleLabel*: Label

proc newCard*(titleText: string = ""): Card

type
  CardTextBehaviour* = ref object of DataBehaviour

# --- forward declarations (auto) ---
method validateData*(self: CardTextBehaviour)
method validateData*(self: CardTextBehaviour) =
  let c = Card(self.component)
  if not c.titleLabel.isNil:
    c.titleLabel.text = self.value.toString()

proc newCard*(titleText: string = ""): Card =
  result = Card()
  result.initComponent("Card", "Box")
  result.addTypeClasses("Card", "Box")
  Box(result).registerBoxBehaviours()

  let vheader = newVBox()
  vheader.id = "card-title-container"
  vheader.addClass("card-title-container")

  let hbox = newHBox()
  hbox.id = "card-title-box"
  hbox.addClass("card-title-box")

  result.titleLabel = newLabel(titleText)
  result.titleLabel.id = "card-title-label"
  result.titleLabel.addClass("card-title-label")
  discard hbox.addComponent(result.titleLabel)

  let divider = newComponent()
  divider.id = "card-title-line"
  divider.addClass("card-title-line")

  discard vheader.addComponent(hbox)
  discard vheader.addComponent(divider)
  discard result.addComponent(vheader)

  result.behaviours.register("text", proc(c: ComponentRoot): Behaviour =
    let b = CardTextBehaviour(); b.initBehaviour(c); b
  )
  if titleText.len > 0:
    result.text = titleText
