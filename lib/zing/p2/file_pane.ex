defmodule Zing.P2.FilePane do
  @moduledoc """
  Phase 2: File Pane - A Yazi-like file browser with Miller columns navigation.

  This app displays a three-pane file browser interface:
  - Left pane: Parent directory contents
  - Middle pane: Current directory contents (with cursor)
  - Right pane: Preview of selected file or directory

  ## Launching

      mix zing.launch.p2_filepane

  ## Controls

  - j/Down: Move cursor down
  - k/Up: Move cursor up
  - l/Right: Enter selected directory
  - h/Left: Go to parent directory
  - q: Quit application

  ## Features

  - Miller columns layout with three panes
  - File previews for text files (first 50 lines)
  - Directory previews (first 100 entries)
  - Status bar with file information
  - Directories sorted before files, alphabetically
  - Hidden files shown
  - Visual distinction between files and directories
  """

  use TermUI.Elm
  import Bitwise

  alias TermUI.Event
  alias TermUI.Renderer.Style

  @preview_text_lines 50
  @preview_dir_entries 100
  @default_terminal_width 80
  @default_terminal_height 24
  @max_parent_column_width 35
  @min_column_width 20
  @divider_padding 1

  ## TermUI.Elm Callbacks

  @doc """
  Initializes the file browser state.

  Starts in the current working directory and loads initial directory contents.

  ## Parameters

  - `_opts` - Initialization options (unused)

  ## Returns

  Initial state map with current directory, file entries, and cursor position.
  """
  def init(_opts) do
    current_path = File.cwd!()
    current_entries = read_directory(current_path)
    parent_path = get_parent_path(current_path)
    parent_entries = if parent_path, do: read_directory(parent_path), else: []

    # Find which directory we came from in parent
    parent_cursor = find_parent_cursor(parent_path, current_path, parent_entries)

    # Get preview of first item
    preview_content = get_preview_content(current_entries, 0)

    %{
      current_path: current_path,
      current_entries: current_entries,
      parent_entries: parent_entries,
      preview_content: preview_content,
      current_cursor: 0,
      parent_cursor: parent_cursor,
      terminal_width: @default_terminal_width,
      terminal_height: @default_terminal_height
    }
  end

  @doc """
  Converts terminal events to application messages.

  ## Parameters

  - `event` - The terminal event
  - `_state` - Current application state (unused)

  ## Returns

  - `{:msg, :move_down}` - Move cursor down
  - `{:msg, :move_up}` - Move cursor up
  - `{:msg, :enter_dir}` - Enter selected directory
  - `{:msg, :parent_dir}` - Go to parent directory
  - `{:msg, :quit}` - Quit application
  - `{:msg, {:resize, width, height}}` - Terminal resized
  - `:ignore` - For all other events
  """
  def event_to_msg(%Event.Key{key: :down}, _state), do: {:msg, :move_down}
  def event_to_msg(%Event.Key{key: "j"}, _state), do: {:msg, :move_down}
  def event_to_msg(%Event.Key{key: :up}, _state), do: {:msg, :move_up}
  def event_to_msg(%Event.Key{key: "k"}, _state), do: {:msg, :move_up}
  def event_to_msg(%Event.Key{key: :right}, _state), do: {:msg, :enter_dir}
  def event_to_msg(%Event.Key{key: "l"}, _state), do: {:msg, :enter_dir}
  def event_to_msg(%Event.Key{key: :left}, _state), do: {:msg, :parent_dir}
  def event_to_msg(%Event.Key{key: "h"}, _state), do: {:msg, :parent_dir}
  def event_to_msg(%Event.Key{key: "q"}, _state), do: {:msg, :quit}
  def event_to_msg(%Event.Resize{width: width, height: height}, _state), do: {:msg, {:resize, width, height}}
  def event_to_msg(_event, _state), do: :ignore

  @doc """
  Handles application messages and updates state.

  ## Parameters

  - `msg` - The message to process
  - `state` - Current application state

  ## Returns

  A tuple of `{new_state, commands}` where:
  - `new_state` - Updated state map
  - `commands` - List of commands to execute
  """
  def update(:move_down, state) do
    max_index = max(0, length(state.current_entries) - 1)
    new_cursor = min(state.current_cursor + 1, max_index)
    preview_content = get_preview_content(state.current_entries, new_cursor)

    {%{state | current_cursor: new_cursor, preview_content: preview_content}, []}
  end

  def update(:move_up, state) do
    new_cursor = max(state.current_cursor - 1, 0)
    preview_content = get_preview_content(state.current_entries, new_cursor)

    {%{state | current_cursor: new_cursor, preview_content: preview_content}, []}
  end

  def update(:enter_dir, state) do
    case Enum.at(state.current_entries, state.current_cursor) do
      %{type: :directory, path: new_path} ->
        # Enter the directory
        parent_entries = state.current_entries
        parent_cursor = state.current_cursor
        current_entries = read_directory(new_path)
        preview_content = get_preview_content(current_entries, 0)

        new_state = %{
          state
          | current_path: new_path,
            parent_entries: parent_entries,
            current_entries: current_entries,
            preview_content: preview_content,
            current_cursor: 0,
            parent_cursor: parent_cursor
        }

        {new_state, []}

      _ ->
        # Not a directory, do nothing
        {state, []}
    end
  end

  def update(:parent_dir, state) do
    parent_path = get_parent_path(state.current_path)

    if parent_path do
      # Go to parent directory
      grandparent_path = get_parent_path(parent_path)
      grandparent_entries = if grandparent_path, do: read_directory(grandparent_path), else: []
      current_entries = read_directory(parent_path)

      # Find which directory we came from
      new_cursor = find_parent_cursor(parent_path, state.current_path, current_entries)
      grandparent_cursor = find_parent_cursor(grandparent_path, parent_path, grandparent_entries)

      preview_content = get_preview_content(current_entries, new_cursor)

      new_state = %{
        state
        | current_path: parent_path,
          parent_entries: grandparent_entries,
          current_entries: current_entries,
          preview_content: preview_content,
          current_cursor: new_cursor,
          parent_cursor: grandparent_cursor
      }

      {new_state, []}
    else
      # Already at root
      {state, []}
    end
  end

  def update({:resize, width, height}, state) do
    {%{state | terminal_width: width, terminal_height: height}, []}
  end

  def update(:quit, state) do
    {state, [:quit]}
  end

  @doc """
  Renders the application UI.

  Displays three panes (parent, current, preview) and a status bar.

  ## Parameters

  - `state` - Current application state

  ## Returns

  A TermUI render tree.
  """
  def view(state) do
    # Calculate column widths based on terminal size
    widths = calculate_column_widths(state)

    status_bar = render_status_bar(state)
    help_bar = render_help_bar()

    # Render panes with calculated widths
    parent_pane = render_parent_pane(state, widths.parent)
    divider1 = render_divider(widths.height)
    current_pane = render_current_pane(state, widths.current)
    divider2 = render_divider(widths.height)
    preview_pane = render_preview_pane(state, widths.preview)

    # Three columns with dividers between them
    stack(:vertical, [
      status_bar,
      stack(:horizontal, [parent_pane, divider1, current_pane, divider2, preview_pane]),
      help_bar
    ])
  end

  ## Private Helper Functions - File System Operations

  defp read_directory(path) do
    case File.ls(path) do
      {:ok, entries} ->
        entries
        |> Enum.map(&build_entry(path, &1))
        |> Enum.filter(& &1)
        |> Enum.sort_by(&{&1.type != :directory, String.downcase(&1.name)})

      {:error, _reason} ->
        []
    end
  end

  defp build_entry(parent_path, name) do
    path = Path.join(parent_path, name)

    case File.stat(path) do
      {:ok, stat} ->
        %{
          name: name,
          path: path,
          type: get_file_type(stat),
          size: stat.size,
          permissions: format_permissions(stat.mode),
          modified: stat.mtime
        }

      {:error, _reason} ->
        nil
    end
  end

  defp get_file_type(%File.Stat{type: type}), do: type

  defp get_parent_path("/"), do: nil

  defp get_parent_path(path) do
    parent = Path.dirname(path)
    if parent == path, do: nil, else: parent
  end

  defp find_parent_cursor(nil, _current_path, _entries), do: 0

  defp find_parent_cursor(_parent_path, current_path, entries) do
    current_name = Path.basename(current_path)

    Enum.find_index(entries, fn entry -> entry.name == current_name end) || 0
  end

  defp get_preview_content([], _index), do: {:empty, "Empty directory"}

  defp get_preview_content(entries, index) do
    case Enum.at(entries, index) do
      nil ->
        {:empty, "No selection"}

      %{type: :directory, path: path} ->
        case File.ls(path) do
          {:ok, items} ->
            preview_entries =
              items
              |> Enum.take(@preview_dir_entries)
              |> Enum.map(&build_entry(path, &1))
              |> Enum.filter(& &1)
              |> Enum.sort_by(&{&1.type != :directory, String.downcase(&1.name)})

            {:directory, preview_entries}

          {:error, :eacces} ->
            {:error, "Permission denied"}

          {:error, reason} ->
            {:error, "Error: #{inspect(reason)}"}
        end

      %{type: :file, path: path} ->
        if is_text_file?(path) do
          case File.read(path) do
            {:ok, content} ->
              lines =
                content
                |> String.split("\n")
                |> Enum.take(@preview_text_lines)

              {:text, lines}

            {:error, :eacces} ->
              {:error, "Permission denied"}

            {:error, reason} ->
              {:error, "Error: #{inspect(reason)}"}
          end
        else
          {:binary, "Binary file"}
        end

      _ ->
        {:error, "Cannot preview"}
    end
  end

  defp is_text_file?(path) do
    # Simple heuristic: try to read first 512 bytes and check for null bytes
    case File.read(path) do
      {:ok, content} ->
        sample = String.slice(content, 0, 512)
        not String.contains?(sample, <<0>>)

      {:error, _} ->
        false
    end
  end

  ## Private Helper Functions - Formatting

  defp format_permissions(mode) do
    # Convert file mode to rwx format
    user = format_permission_trio(Bitwise.>>>(mode, 6))
    group = format_permission_trio(Bitwise.>>>(mode, 3))
    other = format_permission_trio(mode)

    user <> group <> other
  end

  defp format_permission_trio(mode) do
    r = if (mode &&& 4) != 0, do: "r", else: "-"
    w = if (mode &&& 2) != 0, do: "w", else: "-"
    x = if (mode &&& 1) != 0, do: "x", else: "-"

    r <> w <> x
  end

  defp format_size(size) when size < 1024, do: "#{size}B"
  defp format_size(size) when size < 1024 * 1024, do: "#{Float.round(size / 1024, 1)}K"
  defp format_size(size) when size < 1024 * 1024 * 1024, do: "#{Float.round(size / (1024 * 1024), 1)}M"
  defp format_size(size), do: "#{Float.round(size / (1024 * 1024 * 1024), 1)}G"

  defp format_datetime({{year, month, day}, {hour, minute, _second}}) do
    "#{year}-#{pad(month)}-#{pad(day)} #{pad(hour)}:#{pad(minute)}"
  end

  defp pad(num) when num < 10, do: "0#{num}"
  defp pad(num), do: "#{num}"

  ## Private Helper Functions - Layout Calculation

  defp calculate_column_widths(state) do
    # Calculate parent column width based on longest filename (capped)
    parent_width = calculate_parent_width(state.parent_entries)

    # Calculate remaining width for current and preview columns
    # Account for 2 dividers (each is 1 char + padding on both sides)
    divider_space = 2 * (1 + 2 * @divider_padding)
    remaining_width = max(state.terminal_width - parent_width - divider_space, @min_column_width * 2)

    # Split remaining width equally between current and preview
    current_width = div(remaining_width, 2)
    preview_width = remaining_width - current_width

    # Reserve lines for status bar and help bar
    content_height = max(state.terminal_height - 2, 10)

    %{
      parent: parent_width,
      current: current_width,
      preview: preview_width,
      height: content_height
    }
  end

  defp calculate_parent_width(entries) do
    if Enum.empty?(entries) do
      @min_column_width
    else
      max_length =
        entries
        |> Enum.map(fn entry ->
          # Add 1 for "/" suffix on directories
          length = String.length(entry.name)
          if entry.type == :directory, do: length + 1, else: length
        end)
        |> Enum.max()

      # Add padding for readability
      width = max_length + 2

      # Cap at max parent column width
      min(@max_parent_column_width, max(width, @min_column_width))
    end
  end

  ## Private Helper Functions - Rendering

  defp render_status_bar(state) do
    selected_entry = Enum.at(state.current_entries, state.current_cursor)

    status_text =
      if selected_entry do
        "#{state.current_path} | #{selected_entry.name} | #{format_size(selected_entry.size)} | #{selected_entry.permissions} | #{format_datetime(selected_entry.modified)}"
      else
        "#{state.current_path} | No files"
      end

    text(status_text, Style.new(fg: :black, bg: :white))
  end

  defp render_help_bar do
    help_text = "j/k:up/down  h/l:parent/enter  q:quit"
    text(help_text, Style.new(fg: :white, dim: true))
  end

  defp render_divider(height) do
    divider_style = Style.new(fg: :white, dim: true)
    padding = String.duplicate(" ", @divider_padding)
    divider_line = padding <> "|" <> padding

    # Create a vertical stack of divider lines
    divider_lines =
      List.duplicate(divider_line, height)
      |> Enum.map(&text(&1, divider_style))

    stack(:vertical, divider_lines)
  end

  defp pad_or_truncate(text_content, width) do
    length = String.length(text_content)

    cond do
      length > width ->
        # Truncate with ellipsis if too long
        String.slice(text_content, 0, width - 3) <> "..."

      length < width ->
        # Pad with spaces if too short
        text_content <> String.duplicate(" ", width - length)

      true ->
        text_content
    end
  end

  defp render_parent_pane(state, width) do
    title_text = pad_or_truncate("Parent", width)
    title = text(title_text, Style.new(fg: :yellow, bold: true))

    entries =
      if Enum.empty?(state.parent_entries) do
        [text(pad_or_truncate("", width), Style.new())]
      else
        state.parent_entries
        |> Enum.with_index()
        |> Enum.map(fn {entry, idx} ->
          is_selected = idx == state.parent_cursor
          render_entry(entry, is_selected, false, width)
        end)
      end

    stack(:vertical, [title | entries])
  end

  defp render_current_pane(state, width) do
    title_text = pad_or_truncate("Current", width)
    title = text(title_text, Style.new(fg: :green, bold: true))

    entries =
      if Enum.empty?(state.current_entries) do
        [text(pad_or_truncate("(empty)", width), Style.new(dim: true))]
      else
        state.current_entries
        |> Enum.with_index()
        |> Enum.map(fn {entry, idx} ->
          is_selected = idx == state.current_cursor
          render_entry(entry, is_selected, true, width)
        end)
      end

    stack(:vertical, [title | entries])
  end

  defp render_preview_pane(state, width) do
    title_text = pad_or_truncate("Preview", width)
    title = text(title_text, Style.new(fg: :blue, bold: true))

    content =
      case state.preview_content do
        {:directory, entries} ->
          if Enum.empty?(entries) do
            [text(pad_or_truncate("(empty directory)", width), Style.new(dim: true))]
          else
            Enum.map(entries, fn entry ->
              render_entry(entry, false, false, width)
            end)
          end

        {:text, lines} ->
          Enum.map(lines, fn line ->
            text(pad_or_truncate(line, width), Style.new())
          end)

        {:binary, msg} ->
          [text(pad_or_truncate(msg, width), Style.new(fg: :yellow, dim: true))]

        {:error, msg} ->
          [text(pad_or_truncate(msg, width), Style.new(fg: :red))]

        {:empty, msg} ->
          [text(pad_or_truncate(msg, width), Style.new(dim: true))]
      end

    stack(:vertical, [title | content])
  end

  defp render_entry(entry, is_selected, is_current_pane, width) do
    display_name =
      if entry.type == :directory do
        entry.name <> "/"
      else
        entry.name
      end

    # Pad or truncate to exact width
    padded_name = pad_or_truncate(display_name, width)

    style =
      cond do
        is_selected and is_current_pane ->
          Style.new(fg: :black, bg: :cyan, bold: true)

        is_selected ->
          Style.new(fg: :cyan, bold: true)

        entry.type == :directory ->
          Style.new(fg: :cyan)

        true ->
          Style.new()
      end

    text(padded_name, style)
  end
end
