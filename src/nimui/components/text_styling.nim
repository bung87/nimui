## Styled spans for TextField / TextArea:
##
##   area.setStyleSpans(highlight(area.text, "nim"))      # see util/syntax_highlight
##   area.registerEvent(EventChange, proc(e: UIEvent) = area.setStyleSpans(highlight(area.text, "nim")))
##
## Spans are positions into the text; after the text changes they must be recomputed (the old spans keep their
## positions until you do). Selection colours win over spans.
import ../core/component
import ../validation/invalidation_flags
import ../util/text_span
export text_span

proc setStyleSpans*(c: Component, spans: seq[TextSpan]) =
  let ti = c.getTextInput()
  if ti.isNil: return
  ti.inputData.styleSpans = spans
  inc ti.inputData.styleSpansRev
  ti.invalidateComponent(InvalidationFlag.Data)

proc clearStyleSpans*(c: Component) = c.setStyleSpans(@[])

proc styleSpans*(c: Component): seq[TextSpan] =
  let ti = c.getTextInput()
  if ti.isNil: @[] else: ti.inputData.styleSpans
