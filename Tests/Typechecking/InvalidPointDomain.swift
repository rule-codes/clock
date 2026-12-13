import Point
import Tagged
import Vector

let p = Tagged<UInt8, Point<2, Int>>(_unchecked: Point(coordinates: Vector([1, 2])))
let invalid: Tagged<UInt16, Point<2, Int>> = p
