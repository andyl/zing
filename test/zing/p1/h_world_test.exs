defmodule Zing.P1.HWorldTest do
  use ExUnit.Case, async: true

  alias Zing.P1.HWorld
  alias TermUI.Event

  describe "init/1" do
    test "initializes state with counter at 0" do
      assert %{counter: 0} = HWorld.init([])
    end

    test "initializes state with counter at 0 regardless of options" do
      assert %{counter: 0} = HWorld.init(foo: :bar)
    end
  end

  describe "event_to_msg/2" do
    setup do
      state = %{counter: 0}
      {:ok, state: state}
    end

    test "returns :increment message for right arrow key", %{state: state} do
      event = Event.key(:right)
      assert {:msg, :increment} = HWorld.event_to_msg(event, state)
    end

    test "returns :decrement message for left arrow key", %{state: state} do
      event = Event.key(:left)
      assert {:msg, :decrement} = HWorld.event_to_msg(event, state)
    end

    test "returns :quit message for 'q' key", %{state: state} do
      event = Event.key("q")
      assert {:msg, :quit} = HWorld.event_to_msg(event, state)
    end

    test "ignores other keyboard events", %{state: state} do
      assert :ignore = HWorld.event_to_msg(Event.key(:up), state)
      assert :ignore = HWorld.event_to_msg(Event.key(:down), state)
      assert :ignore = HWorld.event_to_msg(Event.key(:enter), state)
      assert :ignore = HWorld.event_to_msg(Event.key("a"), state)
      assert :ignore = HWorld.event_to_msg(Event.key("Q"), state)
    end

    test "ignores mouse events", %{state: state} do
      event = Event.mouse(:click, :left, 10, 10)
      assert :ignore = HWorld.event_to_msg(event, state)
    end

    test "ignores focus events", %{state: state} do
      event = Event.focus(:gained)
      assert :ignore = HWorld.event_to_msg(event, state)
    end
  end

  describe "update/2" do
    test "increments counter on :increment message" do
      state = %{counter: 0}
      assert {%{counter: 1}, []} = HWorld.update(:increment, state)
    end

    test "increments counter from positive value" do
      state = %{counter: 5}
      assert {%{counter: 6}, []} = HWorld.update(:increment, state)
    end

    test "increments counter from negative value" do
      state = %{counter: -3}
      assert {%{counter: -2}, []} = HWorld.update(:increment, state)
    end

    test "decrements counter on :decrement message" do
      state = %{counter: 0}
      assert {%{counter: -1}, []} = HWorld.update(:decrement, state)
    end

    test "decrements counter from positive value" do
      state = %{counter: 5}
      assert {%{counter: 4}, []} = HWorld.update(:decrement, state)
    end

    test "decrements counter from negative value" do
      state = %{counter: -3}
      assert {%{counter: -4}, []} = HWorld.update(:decrement, state)
    end

    test "returns quit command on :quit message" do
      state = %{counter: 0}
      assert {^state, [:quit]} = HWorld.update(:quit, state)
    end

    test "quit does not modify state" do
      state = %{counter: 42}
      assert {^state, [:quit]} = HWorld.update(:quit, state)
    end
  end

  describe "view/1" do
    test "renders a view tree without error" do
      state = %{counter: 0}
      view = HWorld.view(state)

      # View should return a TermUI RenderNode struct
      assert %TermUI.Component.RenderNode{} = view
      assert view.type == :stack
      assert view.direction == :vertical
    end

    test "view contains counter value in the output" do
      state = %{counter: 42}
      view = HWorld.view(state)

      # Convert view to string representation and verify counter is present
      view_string = inspect(view)
      assert view_string =~ "Counter: 42"
    end

    test "view contains HELLO WORLD text" do
      state = %{counter: 0}
      view = HWorld.view(state)

      # Convert view to string representation and verify text is present
      view_string = inspect(view)
      assert view_string =~ "HELLO WORLD"
    end

    test "view contains help text" do
      state = %{counter: 0}
      view = HWorld.view(state)

      # Convert view to string representation and verify help text is present
      view_string = inspect(view)
      assert view_string =~ "Use left/right to increment/decrement, q to quit"
    end

    test "view works with negative counter values" do
      state = %{counter: -15}
      view = HWorld.view(state)

      view_string = inspect(view)
      assert view_string =~ "Counter: -15"
    end
  end
end
