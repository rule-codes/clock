import Displacement
import Vector

let d = Displacement(components: Vector<3, Int>([1, 2, 3]))
let invalid: Displacement<2, Int> = d
