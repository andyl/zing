defmodule Zing.P1.HWorld do
  @moduledoc """
  Phase 1: Hello World - A simple TermUI application demonstrating basic counter functionality.

  This app displays "HELLO WORLD" with a counter that can be incremented or decremented
  using the left and right arrow keys.

  ## Launching

      mix zing.launch.p1_hworld

  ## Controls

  - Left Arrow: Decrement counter
  - Right Arrow: Increment counter
  - 'q': Quit application
  """

  use TermUI.Elm

  alias TermUI.Event
  alias TermUI.Renderer.Style

  @doc """
  Initializes the application state with a counter set to 0.

  ## Parameters

  - `_opts` - Initialization options (unused)

  ## Returns

  Initial state map with counter at 0.
  """
  def init(_opts) do
    %{counter: 0}
  end

  @doc """
  Converts terminal events to application messages.

  ## Parameters

  - `event` - The terminal event (keyboard, mouse, etc.)
  - `_state` - Current application state (unused)

  ## Returns

  - `{:msg, :increment}` - When right arrow is pressed
  - `{:msg, :decrement}` - When left arrow is pressed
  - `{:msg, :quit}` - When 'q' is pressed
  - `:ignore` - For all other events
  """
  def event_to_msg(%Event.Key{key: :right}, _state), do: {:msg, :increment}
  def event_to_msg(%Event.Key{key: :left}, _state), do: {:msg, :decrement}
  def event_to_msg(%Event.Key{key: "q"}, _state), do: {:msg, :quit}
  def event_to_msg(_event, _state), do: :ignore

  @doc """
  Handles application messages and updates state.

  ## Parameters

  - `msg` - The message to process (:increment, :decrement, or :quit)
  - `state` - Current application state

  ## Returns

  A tuple of `{new_state, commands}` where:
  - `new_state` - Updated state map
  - `commands` - List of commands to execute ([:quit] or [])
  """
  def update(:increment, state) do
    {%{state | counter: state.counter + 1}, []}
  end

  def update(:decrement, state) do
    {%{state | counter: state.counter - 1}, []}
  end

  def update(:quit, state) do
    {state, [:quit]}
  end

  @doc """
  Renders the application UI.

  Displays three lines:
  1. "HELLO WORLD" in bold cyan
  2. "Counter: X" in green where X is the current counter value
  3. Help text in dim gray

  ## Parameters

  - `state` - Current application state

  ## Returns

  A TermUI render tree (vertical stack of text elements).
  """
  def view(state) do
    stack(:vertical, [
      text("HELLO WORLD", Style.new(fg: :cyan, bold: true)),
      text("Counter: #{state.counter}", Style.new(fg: :green)),
      text("Use left/right to increment/decrement, q to quit", Style.new(fg: :white, dim: true))
    ])
  end
end
