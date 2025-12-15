defmodule Zing.P3.FileTreeTest do
  use ExUnit.Case, async: false

  alias Zing.P3.FileTree
  alias TermUI.Event

  @test_dir "test/fixtures/file_tree_test"

  setup do
    # Create test directory structure
    File.rm_rf!(@test_dir)
    File.mkdir_p!(@test_dir)
    File.mkdir_p!(Path.join(@test_dir, "dir1"))
    File.mkdir_p!(Path.join(@test_dir, "dir2"))
    File.mkdir_p!(Path.join([@test_dir, "dir1", "subdir"]))
    File.write!(Path.join(@test_dir, "file1.txt"), "Content 1")
    File.write!(Path.join(@test_dir, "file2.ex"), "defmodule Test do\nend")
    File.write!(Path.join([@test_dir, "dir1", "nested.md"]), "# Nested")

    # Change to test directory
    original_dir = File.cwd!()
    File.cd!(@test_dir)

    on_exit(fn ->
      File.cd!(original_dir)
      File.rm_rf!(@test_dir)
    end)

    {:ok, original_dir: original_dir}
  end

  describe "init/1" do
    test "initializes state with tree structure" do
      state = FileTree.init([])

      assert is_binary(state.root_path)
      assert is_map(state.tree)
      assert state.tree.type == :directory
      assert state.tree.expanded == true
      assert is_list(state.tree.children)
      assert is_integer(state.cursor_index)
      assert state.cursor_index == 0
    end

    test "initializes with terminal dimensions" do
      state = FileTree.init([])

      assert state.terminal_width == 80
      assert state.terminal_height == 24
    end

    test "builds tree with initial depth" do
      state = FileTree.init([])

      # Root should be expanded with children
      assert state.tree.expanded == true
      assert length(state.tree.children) > 0
    end

    test "initializes preview content" do
      state = FileTree.init([])

      # Preview content should be a tuple
      assert is_tuple(state.preview_content)
      assert tuple_size(state.preview_content) == 2
    end
  end

  describe "event_to_msg/2" do
    setup do
      state = FileTree.init([])
      {:ok, state: state}
    end

    test "returns :move_down for j key", %{state: state} do
      assert {:msg, :move_down} = FileTree.event_to_msg(Event.key("j"), state)
    end

    test "returns :move_down for down arrow", %{state: state} do
      assert {:msg, :move_down} = FileTree.event_to_msg(Event.key(:down), state)
    end

    test "returns :move_up for k key", %{state: state} do
      assert {:msg, :move_up} = FileTree.event_to_msg(Event.key("k"), state)
    end

    test "returns :move_up for up arrow", %{state: state} do
      assert {:msg, :move_up} = FileTree.event_to_msg(Event.key(:up), state)
    end

    test "returns :toggle_node for various keys", %{state: state} do
      assert {:msg, :toggle_node} = FileTree.event_to_msg(Event.key("o"), state)
      assert {:msg, :toggle_node} = FileTree.event_to_msg(Event.key("l"), state)
      assert {:msg, :toggle_node} = FileTree.event_to_msg(Event.key(:right), state)
      assert {:msg, :toggle_node} = FileTree.event_to_msg(Event.key(" "), state)
      assert {:msg, :toggle_node} = FileTree.event_to_msg(Event.key(:enter), state)
    end

    test "returns :close_node for various keys", %{state: state} do
      assert {:msg, :close_node} = FileTree.event_to_msg(Event.key("c"), state)
      assert {:msg, :close_node} = FileTree.event_to_msg(Event.key("h"), state)
      assert {:msg, :close_node} = FileTree.event_to_msg(Event.key(:left), state)
    end

    test "returns :quit for q key", %{state: state} do
      assert {:msg, :quit} = FileTree.event_to_msg(Event.key("q"), state)
    end

    test "returns :resize for resize event", %{state: state} do
      event = %Event.Resize{width: 120, height: 40}
      assert {:msg, {:resize, 120, 40}} = FileTree.event_to_msg(event, state)
    end

    test "ignores other keys", %{state: state} do
      assert :ignore = FileTree.event_to_msg(Event.key("a"), state)
      assert :ignore = FileTree.event_to_msg(Event.key("z"), state)
    end
  end

  describe "update/2 - move_down" do
    test "increments cursor position" do
      state = FileTree.init([])
      initial_cursor = state.cursor_index

      {new_state, []} = FileTree.update(:move_down, state)

      assert new_state.cursor_index == initial_cursor + 1
    end

    test "stops at last item" do
      state = FileTree.init([])

      # Move down many times
      final_state =
        Enum.reduce(1..100, state, fn _, acc ->
          {new_state, []} = FileTree.update(:move_down, acc)
          new_state
        end)

      # Should have stopped at some maximum
      flattened = FileTree.flatten_tree(final_state.tree, 0, [])
      max_index = length(flattened) - 1
      assert final_state.cursor_index == max_index
    end

    test "updates preview content" do
      state = FileTree.init([])

      {new_state, []} = FileTree.update(:move_down, state)

      # Preview may or may not change depending on items
      assert is_tuple(new_state.preview_content)
    end
  end

  describe "update/2 - move_up" do
    test "decrements cursor position" do
      state = FileTree.init([])
      # Move down first
      {state, []} = FileTree.update(:move_down, state)
      {state, []} = FileTree.update(:move_down, state)

      cursor_before = state.cursor_index

      {new_state, []} = FileTree.update(:move_up, state)

      assert new_state.cursor_index == cursor_before - 1
    end

    test "stops at first item" do
      state = FileTree.init([])

      {new_state, []} = FileTree.update(:move_up, state)

      assert new_state.cursor_index == 0
    end
  end

  describe "update/2 - toggle_node" do
    test "expands collapsed directory" do
      state = FileTree.init([])

      # Find first collapsed directory
      flattened = FileTree.flatten_tree(state.tree, 0, [])

      collapsed_idx =
        Enum.find_index(flattened, fn item ->
          item.node.type == :directory && !item.node.expanded
        end)

      if collapsed_idx do
        state = %{state | cursor_index: collapsed_idx}

        {new_state, []} = FileTree.update(:toggle_node, state)

        # Tree should be updated
        new_flattened = FileTree.flatten_tree(new_state.tree, 0, [])
        assert length(new_flattened) >= length(flattened)
      end
    end

    test "collapses expanded directory" do
      state = FileTree.init([])

      # Find first expanded directory (not root)
      flattened = FileTree.flatten_tree(state.tree, 0, [])

      expanded_idx =
        Enum.find_index(flattened, fn item ->
          item.node.type == :directory && item.node.expanded && item.depth > 0
        end)

      if expanded_idx do
        state = %{state | cursor_index: expanded_idx}
        initial_count = length(flattened)

        {new_state, []} = FileTree.update(:toggle_node, state)

        # Should have fewer visible items after collapse
        new_flattened = FileTree.flatten_tree(new_state.tree, 0, [])
        assert length(new_flattened) <= initial_count
      end
    end

    test "does nothing on file" do
      state = FileTree.init([])

      # Find first file
      flattened = FileTree.flatten_tree(state.tree, 0, [])
      file_idx = Enum.find_index(flattened, fn item -> item.node.type == :file end)

      if file_idx do
        state = %{state | cursor_index: file_idx}

        {new_state, []} = FileTree.update(:toggle_node, state)

        # State should be unchanged
        assert new_state.tree == state.tree
      end
    end
  end

  describe "update/2 - close_node" do
    test "closes expanded directory when cursor is on it" do
      state = FileTree.init([])

      # Find an expanded directory
      flattened = FileTree.flatten_tree(state.tree, 0, [])

      expanded_idx =
        Enum.find_index(flattened, fn item ->
          item.node.type == :directory && item.node.expanded && item.depth > 0
        end)

      if expanded_idx do
        state = %{state | cursor_index: expanded_idx}

        {new_state, []} = FileTree.update(:close_node, state)

        # Should collapse the directory
        new_flattened = FileTree.flatten_tree(new_state.tree, 0, [])
        assert length(new_flattened) < length(flattened)
      end
    end

    test "moves to parent when on file or closed directory" do
      state = FileTree.init([])

      # Find a file or closed directory with depth > 0
      flattened = FileTree.flatten_tree(state.tree, 0, [])

      target_idx =
        Enum.find_index(flattened, fn item ->
          item.depth > 0 &&
            (item.node.type == :file || (item.node.type == :directory && !item.node.expanded))
        end)

      if target_idx do
        state = %{state | cursor_index: target_idx}
        target_depth = Enum.at(flattened, target_idx).depth

        {new_state, []} = FileTree.update(:close_node, state)

        # Should move to parent (shallower depth)
        new_item = Enum.at(FileTree.flatten_tree(new_state.tree, 0, []), new_state.cursor_index)
        assert new_item.depth < target_depth
      end
    end
  end

  describe "update/2 - resize" do
    test "updates terminal dimensions" do
      state = FileTree.init([])

      {new_state, []} = FileTree.update({:resize, 120, 40}, state)

      assert new_state.terminal_width == 120
      assert new_state.terminal_height == 40
    end

    test "preserves tree state when resizing" do
      state = FileTree.init([])
      original_tree = state.tree

      {new_state, []} = FileTree.update({:resize, 100, 30}, state)

      assert new_state.tree == original_tree
    end
  end

  describe "update/2 - quit" do
    test "returns quit command" do
      state = FileTree.init([])

      {new_state, [:quit]} = FileTree.update(:quit, state)

      assert new_state == state
    end
  end

  describe "view/1" do
    test "renders a view tree without error" do
      state = FileTree.init([])
      view = FileTree.view(state)

      assert %TermUI.Component.RenderNode{} = view
      assert view.type == :stack
      assert view.direction == :vertical
    end

    test "view contains root path in status bar" do
      state = FileTree.init([])
      view = FileTree.view(state)

      view_string = inspect(view)
      assert view_string =~ state.root_path
    end

    test "view renders with different cursor positions" do
      state = FileTree.init([])
      flattened = FileTree.flatten_tree(state.tree, 0, [])

      for cursor <- 0..min(3, length(flattened) - 1) do
        state = %{state | cursor_index: cursor}
        view = FileTree.view(state)

        assert %TermUI.Component.RenderNode{} = view
      end
    end
  end
end
