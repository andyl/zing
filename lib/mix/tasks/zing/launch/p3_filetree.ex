defmodule Mix.Tasks.Zing.Launch.P3Filetree do
  @moduledoc """
  Launch the Phase 3 File Tree demo application.

  This task starts the TermUI-based file tree browser that demonstrates
  expandable tree navigation similar to NeoTree.

  ## Usage

      mix zing.launch.p3_filetree

  ## Controls

  - j/Down: Move cursor down
  - k/Up: Move cursor up
  - o/l/Right/Space: Open/toggle folder
  - c/h/Left: Close folder or go to parent
  - Enter: Open folder or file
  - q: Quit application

  ## Features

  - Expandable file tree with icons
  - Two-column layout (tree + preview)
  - File and directory previews
  - Status bar with file information
  - Unicode icons for folders and file types
  - Tree-style indentation with visual connectors

  ## Examples

      $ mix zing.launch.p3_filetree

  The application will start in the current working directory and display:
  - Left column: Expandable file tree with Unicode icons
  - Right column: Preview of selected file or directory
  - Status bar with path and file details
  """

  @shortdoc "Launch the Phase 3 File Tree demo app"

  use Mix.Task

  @doc """
  Runs the Phase 3 File Tree demo application.

  This function starts the TermUI runtime with the Zing.P3.FileTree component
  as the root component.

  ## Parameters

  - `_args` - Command line arguments (unused)
  """
  def run(_args) do
    TermUI.Runtime.run(root: Zing.P3.FileTree)
  end
end
