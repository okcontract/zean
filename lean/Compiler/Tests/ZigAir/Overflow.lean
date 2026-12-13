import Compiler.ZigAir.Scalar

namespace Compiler.Tests.ZigAir.Overflow
open Compiler.ZigAir.Scalar

private def pair (op : OverflowOp) (x y : Value) :=
  (overflowProjection op false x y, overflowProjection op true x y)

example : pair .add (.int false 64 18446744073709551615) (.int false 64 1) =
    (.ok (.int false 64 0), .ok (.int false 1 1)) := rfl
example : pair .add (.int true 8 126) (.int true 8 1) =
    (.ok (.int true 8 127), .ok (.int false 1 0)) := rfl
example : pair .sub (.int false 8 0) (.int false 8 1) =
    (.ok (.int false 8 255), .ok (.int false 1 1)) := rfl
example : pair .mul (.int true 8 (-65)) (.int true 8 2) =
    (.ok (.int true 8 126), .ok (.int false 1 1)) := rfl
example : pair .shl (.int true 8 (-64)) (.int false 3 1) =
    (.ok (.int true 8 (-128)), .ok (.int false 1 0)) := rfl
example : pair .shl (.int false 8 129) (.int false 3 1) =
    (.ok (.int false 8 2), .ok (.int false 1 1)) := rfl
example : pair .shl (.int false 8 1) (.int false 8 8) =
    (.error .malformed, .error .malformed) := rfl

end Compiler.Tests.ZigAir.Overflow
