defmodule Mix.Tasks.Zing.Launch.P1Hworld do
  @moduledoc """
  Launch the Phase 1 Hello World demo application.

  This task starts the TermUI-based Hello World application that demonstrates
  basic counter functionality with keyboard controls.

  ## Usage

      mix zing.launch.p1_hworld

  ## Controls

  - Left Arrow: Decrement counter
  - Right Arrow: Increment counter
  - 'q': Quit application

  ## Examples

      $ mix zing.launch.p1_hworld

  The application will start and display:
  - "HELLO WORLD" header
  - Current counter value
  - Help text with controls
  """

  @shortdoc "Launch the Phase 1 Hello World demo app"

  use Mix.Task

  @doc """
  Runs the Phase 1 Hello World demo application.

  This function starts the TermUI runtime with the Zing.P1.HWorld component
  as the root component.

  ## Parameters

  - `_args` - Command line arguments (unused)
  """
  def run(_args) do
    TermUI.Runtime.run(root: Zing.P1.HWorld)
  end
end
