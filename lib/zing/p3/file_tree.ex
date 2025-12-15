defmodule Zing.P3.FileTree do
  @moduledoc """
  Phase 3: File Tree - A NeoTree-like file browser with expandable tree navigation.

  This app displays a two-column file browser interface:
  - Left column: Expandable file tree with icons
  - Right column: Preview of selected file or directory

  ## Launching

      mix zing.launch.p3_filetree

  ## Controls

  - j/Down: Move cursor down
  - k/Up: Move cursor up
  - o/l/Right/Space: Open/toggle folder
  - c/h/Left: Close folder or go to parent
  - Enter: Open folder or file
  - q: Quit application

  ## Features

  - Tree-like display with expand/collapse
  - File previews for text files (first 50 lines)
  - Directory previews (file listing)
  - Status bar with file information
  - Unicode icons for folders and files
  - Responsive layout with resize handling
  """

  use TermUI.Elm
  import Bitwise

  alias TermUI.Event
  alias TermUI.Renderer.Style

  @preview_text_lines 50
  @default_terminal_width 80
  @default_terminal_height 24
  @min_tree_column_width 25
  @max_tree_column_width 50
  @tree_indent 2
  @initial_depth 2
  @divider_padding 1

  # Unicode icons
  @icon_folder_closed "📁"
  @icon_folder_open "📂"
  @icon_file_default "📄"
  @icon_file_code "📋"
  @icon_file_markdown "📝"
  @icon_tree_line "│"
  @icon_tree_branch "├"

  ## TermUI.Elm Callbacks

  @doc """
  Initializes the file tree browser state.

  Starts in the current working directory and builds initial tree structure.

  ## Parameters

  - `_opts` - Initialization options (unused)

  ## Returns

  Initial state map with tree, cursor position, and terminal dimensions.
  """
  def init(_opts) do
    current_path = File.cwd!()
    tree = build_tree(current_path, @initial_depth, true)

    # Cursor starts at position 0 (first item in flattened tree)
    cursor_index = 0
    flattened = flatten_tree(tree, 0, [])
    preview_content = get_preview_for_cursor(flattened, cursor_index)

    %{
      root_path: current_path,
      tree: tree,
      cursor_index: cursor_index,
      preview_content: preview_content,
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
  - `{:msg, :toggle_node}` - Toggle folder expansion
  - `{:msg, :close_node}` - Close folder
  - `{:msg, :quit}` - Quit application
  - `{:msg, {:resize, width, height}}` - Terminal resized
  - `:ignore` - For all other events
  """
  def event_to_msg(%Event.Key{key: :down}, _state), do: {:msg, :move_down}
  def event_to_msg(%Event.Key{key: "j"}, _state), do: {:msg, :move_down}
  def event_to_msg(%Event.Key{key: :up}, _state), do: {:msg, :move_up}
  def event_to_msg(%Event.Key{key: "k"}, _state), do: {:msg, :move_up}
  def event_to_msg(%Event.Key{key: :right}, _state), do: {:msg, :toggle_node}
  def event_to_msg(%Event.Key{key: "l"}, _state), do: {:msg, :toggle_node}
  def event_to_msg(%Event.Key{key: "o"}, _state), do: {:msg, :toggle_node}
  def event_to_msg(%Event.Key{key: " "}, _state), do: {:msg, :toggle_node}
  def event_to_msg(%Event.Key{key: :enter}, _state), do: {:msg, :toggle_node}
  def event_to_msg(%Event.Key{key: :left}, _state), do: {:msg, :close_node}
  def event_to_msg(%Event.Key{key: "h"}, _state), do: {:msg, :close_node}
  def event_to_msg(%Event.Key{key: "c"}, _state), do: {:msg, :close_node}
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
    flattened = flatten_tree(state.tree, 0, [])
    max_index = max(0, length(flattened) - 1)
    new_cursor = min(state.cursor_index + 1, max_index)
    preview_content = get_preview_for_cursor(flattened, new_cursor)

    {%{state | cursor_index: new_cursor, preview_content: preview_content}, []}
  end

  def update(:move_up, state) do
    new_cursor = max(state.cursor_index - 1, 0)
    flattened = flatten_tree(state.tree, 0, [])
    preview_content = get_preview_for_cursor(flattened, new_cursor)

    {%{state | cursor_index: new_cursor, preview_content: preview_content}, []}
  end

  def update(:toggle_node, state) do
    flattened = flatten_tree(state.tree, 0, [])
    current_item = Enum.at(flattened, state.cursor_index)

    if current_item && current_item.node.type == :directory do
      new_tree = toggle_node_in_tree(state.tree, current_item.node.path)
      new_flattened = flatten_tree(new_tree, 0, [])
      preview_content = get_preview_for_cursor(new_flattened, state.cursor_index)

      {%{state | tree: new_tree, preview_content: preview_content}, []}
    else
      {state, []}
    end
  end

  def update(:close_node, state) do
    flattened = flatten_tree(state.tree, 0, [])
    current_item = Enum.at(flattened, state.cursor_index)

    if current_item && current_item.node.type == :directory && current_item.node.expanded do
      # Close current node
      new_tree = toggle_node_in_tree(state.tree, current_item.node.path)
      new_flattened = flatten_tree(new_tree, 0, [])
      preview_content = get_preview_for_cursor(new_flattened, state.cursor_index)

      {%{state | tree: new_tree, preview_content: preview_content}, []}
    else
      # Move to parent node
      if current_item && current_item.depth > 0 do
        parent_path = Path.dirname(current_item.node.path)
        new_cursor = Enum.find_index(flattened, fn item -> item.node.path == parent_path end) || state.cursor_index
        preview_content = get_preview_for_cursor(flattened, new_cursor)

        {%{state | cursor_index: new_cursor, preview_content: preview_content}, []}
      else
        {state, []}
      end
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

  Displays tree column, divider, preview column, and status bar.

  ## Parameters

  - `state` - Current application state

  ## Returns

  A TermUI render tree.
  """
  def view(state) do
    # Calculate column widths
    widths = calculate_column_widths(state)

    status_bar = render_status_bar(state, widths.total)
    help_bar = render_help_bar(widths.total)

    # Render columns
    tree_column = render_tree_column(state, widths.tree)
    divider = render_divider(widths.height)
    preview_column = render_preview_column(state, widths.preview)

    # Layout
    stack(:vertical, [
      status_bar,
      stack(:horizontal, [tree_column, divider, preview_column]),
      help_bar
    ])
  end

  ## Private Helper Functions - Tree Building

  defp build_tree(path, max_depth, is_root \\ false) do
    case File.stat(path) do
      {:ok, stat} ->
        node = %{
          name: if(is_root, do: Path.basename(path) <> "/", else: Path.basename(path)),
          path: path,
          type: get_file_type(stat),
          expanded: is_root,  # Root starts expanded
          size: stat.size,
          permissions: format_permissions(stat.mode),
          modified: stat.mtime,
          children: nil
        }

        if node.type == :directory && (is_root || max_depth > 0) do
          load_children(node, max_depth - 1)
        else
          node
        end

      {:error, _} ->
        nil
    end
  end

  defp load_children(node, remaining_depth) do
    case File.ls(node.path) do
      {:ok, entries} ->
        children =
          entries
          |> Enum.map(&Path.join(node.path, &1))
          |> Enum.map(&build_tree(&1, remaining_depth))
          |> Enum.filter(& &1)
          |> Enum.sort_by(&{&1.type != :directory, String.downcase(&1.name)})

        %{node | children: children}

      {:error, _} ->
        %{node | children: []}
    end
  end

  defp toggle_node_in_tree(node, target_path) do
    if node.path == target_path && node.type == :directory do
      if node.expanded do
        # Collapse
        %{node | expanded: false}
      else
        # Expand and load children if needed
        if node.children == nil do
          load_children(%{node | expanded: true}, 1)
        else
          %{node | expanded: true}
        end
      end
    else
      # Recursively search in children
      if node.children do
        updated_children =
          Enum.map(node.children, &toggle_node_in_tree(&1, target_path))

        %{node | children: updated_children}
      else
        node
      end
    end
  end

  @doc false
  def flatten_tree(node, depth, acc) do
    item = %{node: node, depth: depth}
    new_acc = acc ++ [item]

    if node.type == :directory && node.expanded && node.children do
      Enum.reduce(node.children, new_acc, fn child, child_acc ->
        flatten_tree(child, depth + 1, child_acc)
      end)
    else
      new_acc
    end
  end

  ## Private Helper Functions - File System Operations

  defp get_file_type(%File.Stat{type: type}), do: type

  defp format_permissions(mode) do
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

  defp get_preview_for_cursor(flattened, cursor_index) do
    case Enum.at(flattened, cursor_index) do
      nil ->
        {:empty, "No selection"}

      %{node: node} ->
        get_preview_content(node)
    end
  end

  defp get_preview_content(%{type: type, path: path, children: children}) when type == :directory do
    if children != nil do
      # Already loaded
      {:directory, children}
    else
      # Load on demand
      case File.ls(path) do
        {:ok, entries} ->
          preview_children =
            entries
            |> Enum.take(100)
            |> Enum.map(&Path.join(path, &1))
            |> Enum.map(&build_tree(&1, 0))
            |> Enum.filter(& &1)
            |> Enum.sort_by(&{&1.type != :directory, String.downcase(&1.name)})

          {:directory, preview_children}

        {:error, :eacces} ->
          {:error, "Permission denied"}

        {:error, reason} ->
          {:error, "Error: #{inspect(reason)}"}
      end
    end
  end

  defp get_preview_content(%{type: _type, path: path}) do
    # Handles :file, :regular, or any other file type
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
  end

  defp is_text_file?(path) do
    case File.read(path) do
      {:ok, content} ->
        sample = String.slice(content, 0, 512)
        not String.contains?(sample, <<0>>)

      {:error, _} ->
        false
    end
  end

  ## Private Helper Functions - Layout Calculation

  defp calculate_column_widths(state) do
    # Calculate tree column width based on content
    flattened = flatten_tree(state.tree, 0, [])

    max_tree_width =
      flattened
      |> Enum.map(fn %{node: node, depth: depth} ->
        indent_width = depth * @tree_indent + 3  # 3 for tree chars
        icon_width = 3  # Unicode icon + space
        name_width = String.length(node.name)
        indent_width + icon_width + name_width
      end)
      |> Enum.max(fn -> @min_tree_column_width end)

    tree_width = min(max(@min_tree_column_width, max_tree_width + 2), @max_tree_column_width)

    # Calculate remaining width for preview
    divider_space = 1 + 2 * @divider_padding
    preview_width = max(state.terminal_width - tree_width - divider_space, 20)

    # Reserve lines for status and help bars
    content_height = max(state.terminal_height - 2, 10)

    %{
      tree: tree_width,
      preview: preview_width,
      height: content_height,
      total: state.terminal_width
    }
  end

  ## Private Helper Functions - Rendering

  defp render_status_bar(state, width) do
    flattened = flatten_tree(state.tree, 0, [])
    current_item = Enum.at(flattened, state.cursor_index)

    status_text =
      if current_item do
        node = current_item.node
        "#{node.path} | #{format_size(node.size)} | #{node.permissions} | #{format_datetime(node.modified)}"
      else
        "#{state.root_path} | No selection"
      end

    text(pad_or_truncate(status_text, width), Style.new(fg: :black, bg: :white))
  end

  defp render_help_bar(width) do
    help_text = "j/k:up/down  o/l:open  c/h:close  q:quit"
    text(pad_or_truncate(help_text, width), Style.new(fg: :white, dim: true))
  end

  defp render_divider(height) do
    divider_style = Style.new(fg: :white, dim: true)
    padding = String.duplicate(" ", @divider_padding)
    divider_line = padding <> "|" <> padding

    divider_lines =
      List.duplicate(divider_line, height)
      |> Enum.map(&text(&1, divider_style))

    stack(:vertical, divider_lines)
  end

  defp render_tree_column(state, width) do
    title_text = pad_or_truncate("File Tree", width)
    title = text(title_text, Style.new(fg: :yellow, bold: true))

    flattened = flatten_tree(state.tree, 0, [])

    lines =
      flattened
      |> Enum.with_index()
      |> Enum.map(fn {%{node: node, depth: depth}, idx} ->
        is_selected = idx == state.cursor_index
        render_tree_line(node, depth, is_selected, width)
      end)

    stack(:vertical, [title | lines])
  end

  defp render_tree_line(node, depth, is_selected, width) do
    # Build indentation with tree characters
    indent = build_tree_indent(depth)

    # Choose icon based on file type
    icon =
      case node.type do
        :directory ->
          if node.expanded, do: @icon_folder_open, else: @icon_folder_closed

        _ ->
          # Handles :file, :regular, or any other file type
          get_file_icon(node.name)
      end

    # Build display name
    display_name = "#{indent}#{icon} #{node.name}"
    padded = pad_or_truncate(display_name, width)

    # Apply style
    style =
      if is_selected do
        Style.new(fg: :black, bg: :cyan, bold: true)
      else
        if node.type == :directory do
          Style.new(fg: :cyan)
        else
          Style.new()
        end
      end

    text(padded, style)
  end

  defp build_tree_indent(0), do: ""

  defp build_tree_indent(depth) do
    # Create proper tree-style indentation
    lines = List.duplicate(@icon_tree_line <> " ", depth - 1)
    corner = @icon_tree_branch <> " "
    Enum.join(lines) <> corner
  end

  defp get_file_icon(filename) do
    cond do
      String.ends_with?(filename, [".ex", ".exs", ".erl", ".rs", ".go", ".py", ".js", ".ts"]) ->
        @icon_file_code

      String.ends_with?(filename, [".md", ".txt", ".rst"]) ->
        @icon_file_markdown

      true ->
        @icon_file_default
    end
  end

  defp render_preview_column(state, width) do
    title_text = pad_or_truncate("Preview", width)
    title = text(title_text, Style.new(fg: :blue, bold: true))

    content =
      case state.preview_content do
        {:directory, children} ->
          if Enum.empty?(children) do
            [text(pad_or_truncate("(empty directory)", width), Style.new(dim: true))]
          else
            Enum.map(children, fn node ->
              icon = if node.type == :directory, do: @icon_folder_closed, else: get_file_icon(node.name)
              line = "#{icon} #{node.name}"
              text(pad_or_truncate(line, width), Style.new())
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

  ## Private Helper Functions - Formatting

  defp format_size(size) when size < 1024, do: "#{size}B"
  defp format_size(size) when size < 1024 * 1024, do: "#{Float.round(size / 1024, 1)}K"
  defp format_size(size) when size < 1024 * 1024 * 1024, do: "#{Float.round(size / (1024 * 1024), 1)}M"
  defp format_size(size), do: "#{Float.round(size / (1024 * 1024 * 1024), 1)}G"

  defp format_datetime({{year, month, day}, {hour, minute, _second}}) do
    "#{year}-#{pad(month)}-#{pad(day)} #{pad(hour)}:#{pad(minute)}"
  end

  defp pad(num) when num < 10, do: "0#{num}"
  defp pad(num), do: "#{num}"

  defp pad_or_truncate(text_content, width) do
    length = String.length(text_content)

    cond do
      length > width ->
        String.slice(text_content, 0, width - 3) <> "..."

      length < width ->
        text_content <> String.duplicate(" ", width - length)

      true ->
        text_content
    end
  end
end
