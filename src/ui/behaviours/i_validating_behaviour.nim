## Contract for behaviours requiring deferred validation updates.

type
  IValidatingBehaviour* = concept b
    b.validate()
