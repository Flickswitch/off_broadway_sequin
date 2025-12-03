defmodule OffBroadwaySequinTest do
  use ExUnit.Case
  doctest OffBroadwaySequin

  test "module loads correctly" do
    assert function_exported?(OffBroadwaySequin, :version, 0)
  end
end
