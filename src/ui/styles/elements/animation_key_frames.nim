## Complete set of keyframes defining a named transition sequence.

import ./animation_key_frame

type
  AnimationKeyFrames* = ref object
    id*: string
    keyFrames*: seq[AnimationKeyFrame]

proc newAnimationKeyFrames*(id: string, keyframes: seq[AnimationKeyFrame]): AnimationKeyFrames =
  AnimationKeyFrames(id: id, keyFrames: keyframes)
