defmodule Mix.Tasks.Zing.Launch.P2Filepane do
  @moduledoc """
  Launch the Phase 2 File Pane demo application.

  This task starts the TermUI-based file browser that demonstrates
  Miller columns navigation similar to Yazi.

  ## Usage

      mix zing.launch.p2_filepane

  ## Controls

  - j/Down: Move cursor down
  - k/Up: Move cursor up
  - l/Right: Enter selected directory
  - h/Left: Go to parent directory
  - q: Quit application

  ## Features

  - Three-pane Miller columns layout
  - File and directory previews
  - Status bar with file information
  - Vim-like navigation keys

  ## Examples

      $ mix zing.launch.p2_filepane

  The application will start in the current working directory and display:
  - Parent directory contents (left pane)
  - Current directory contents (middle pane, with cursor)
  - Preview of selected file or directory (right pane)
  - Status bar with path and file details
  """

  @shortdoc "Launch the Phase 2 File Pane demo app"

  use Mix.Task

  @doc """
  Runs the Phase 2 File Pane demo application.

  This function starts the TermUI runtime with the Zing.P2.FilePane component
  as the root component.

  ## Parameters

  - `_args` - Command line arguments (unused)
  """
  def run(_args) do
    TermUI.Runtime.run(root: Zing.P2.FilePane)
  end
end
