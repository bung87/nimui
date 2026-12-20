## CSS directive extension indicating an inherited style sheet rule lookup.

import ./directive
export directive

type
  DirectiveExtension* = ref object of Directive

proc newDirectiveExtension*(directive: string): DirectiveExtension =
  DirectiveExtension(directive: directive, value: nil, defective: false)
