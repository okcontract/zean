import Compiler.ZigAir.MemoryAir

namespace Compiler.Tests.ZigAir.Panic
open Compiler.ZigAir Memory MemoryAir

private def byte : Ty := .scalar (.int false 8)
private def pointer : Value := .pointer (.pointer true false byte) ⟨0, 0⟩
private def stop : Program := ⟨[], byte,
  .bind 0 (.scalar .unit) (.store (.constant pointer) (.constant (.scalar (.int false 8 42)))) <|
  .bind 1 (.scalar .unit) (.scalar .panic) <|
  .ret (.constant (.scalar (.int false 8 0)))⟩

-- A reached panic preserves earlier writes, and cannot mask a prior fault.
example : stop.run [] ⟨[(0, ⟨8, byte, [], true, false⟩)], 1, 9⟩ =
    (.error (.scalar .safetyPanic), ⟨[(0, ⟨8, byte, [(0, .scalar (.int false 8 42))], true, false⟩)], 1, 9⟩) := rfl
example : stop.run [] {} = (.error .unallocated, {}) := rfl

end Compiler.Tests.ZigAir.Panic
