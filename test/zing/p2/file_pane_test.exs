defmodule Zing.P2.FilePaneTest do
  use ExUnit.Case, async: false

  alias Zing.P2.FilePane
  alias TermUI.Event

  @test_dir "test/fixtures/file_pane_test"

  setup do
    # Create test directory structure
    File.rm_rf!(@test_dir)
    File.mkdir_p!(@test_dir)
    File.mkdir_p!(Path.join(@test_dir, "subdir1"))
    File.mkdir_p!(Path.join(@test_dir, "subdir2"))
    File.write!(Path.join(@test_dir, "file1.txt"), "Hello World\nLine 2\nLine 3")
    File.write!(Path.join(@test_dir, "file2.txt"), "Another file")
    File.write!(Path.join([@test_dir, "subdir1", "nested.txt"]), "Nested content")

    # Change to test directory for consistent testing
    original_dir = File.cwd!()
    File.cd!(@test_dir)

    on_exit(fn ->
      File.cd!(original_dir)
      File.rm_rf!(@test_dir)
    end)

    {:ok, original_dir: original_dir}
  end

  describe "init/1" do
    test "initializes state with current directory" do
      state = FilePane.init([])

      assert is_binary(state.current_path)
      assert is_list(state.current_entries)
      assert is_list(state.parent_entries)
      assert is_integer(state.current_cursor)
      assert state.current_cursor >= 0
      assert is_integer(state.parent_cursor)
    end

    test "loads current directory entries" do
      state = FilePane.init([])

      # Should have our test files
      names = Enum.map(state.current_entries, & &1.name)
      assert "file1.txt" in names
      assert "file2.txt" in names
      assert "subdir1" in names
      assert "subdir2" in names
    end

    test "sorts directories before files" do
      state = FilePane.init([])

      # First entries should be directories
      first_two = Enum.take(state.current_entries, 2)
      assert Enum.all?(first_two, &(&1.type == :directory))
    end

    test "initializes with cursor at 0" do
      state = FilePane.init([])
      assert state.current_cursor == 0
    end

    test "loads preview content for first item" do
      state = FilePane.init([])
      # Preview content should be a tuple with a type tag
      assert is_tuple(state.preview_content)
      assert tuple_size(state.preview_content) == 2
    end
  end

  describe "event_to_msg/2" do
    setup do
      state = FilePane.init([])
      {:ok, state: state}
    end

    test "returns :move_down for j key", %{state: state} do
      assert {:msg, :move_down} = FilePane.event_to_msg(Event.key("j"), state)
    end

    test "returns :move_down for down arrow", %{state: state} do
      assert {:msg, :move_down} = FilePane.event_to_msg(Event.key(:down), state)
    end

    test "returns :move_up for k key", %{state: state} do
      assert {:msg, :move_up} = FilePane.event_to_msg(Event.key("k"), state)
    end

    test "returns :move_up for up arrow", %{state: state} do
      assert {:msg, :move_up} = FilePane.event_to_msg(Event.key(:up), state)
    end

    test "returns :enter_dir for l key", %{state: state} do
      assert {:msg, :enter_dir} = FilePane.event_to_msg(Event.key("l"), state)
    end

    test "returns :enter_dir for right arrow", %{state: state} do
      assert {:msg, :enter_dir} = FilePane.event_to_msg(Event.key(:right), state)
    end

    test "returns :parent_dir for h key", %{state: state} do
      assert {:msg, :parent_dir} = FilePane.event_to_msg(Event.key("h"), state)
    end

    test "returns :parent_dir for left arrow", %{state: state} do
      assert {:msg, :parent_dir} = FilePane.event_to_msg(Event.key(:left), state)
    end

    test "returns :quit for q key", %{state: state} do
      assert {:msg, :quit} = FilePane.event_to_msg(Event.key("q"), state)
    end

    test "ignores other keys", %{state: state} do
      assert :ignore = FilePane.event_to_msg(Event.key("a"), state)
      assert :ignore = FilePane.event_to_msg(Event.key(:enter), state)
    end

    test "returns :resize message for resize event", %{state: state} do
      event = %Event.Resize{width: 120, height: 40}
      assert {:msg, {:resize, 120, 40}} = FilePane.event_to_msg(event, state)
    end
  end

  describe "update/2 - move_down" do
    test "increments cursor position" do
      state = FilePane.init([])
      initial_cursor = state.current_cursor

      {new_state, []} = FilePane.update(:move_down, state)

      assert new_state.current_cursor == initial_cursor + 1
    end

    test "stops at last entry" do
      state = FilePane.init([])
      max_cursor = length(state.current_entries) - 1

      # Move to last entry
      state = %{state | current_cursor: max_cursor}

      {new_state, []} = FilePane.update(:move_down, state)

      assert new_state.current_cursor == max_cursor
    end

    test "updates preview content" do
      state = FilePane.init([])
      initial_preview = state.preview_content

      {new_state, []} = FilePane.update(:move_down, state)

      # Preview should change (unless we're at a boundary)
      if state.current_cursor < length(state.current_entries) - 1 do
        assert new_state.preview_content != initial_preview
      end
    end
  end

  describe "update/2 - move_up" do
    test "decrements cursor position" do
      state = FilePane.init([])
      state = %{state | current_cursor: 2}

      {new_state, []} = FilePane.update(:move_up, state)

      assert new_state.current_cursor == 1
    end

    test "stops at first entry" do
      state = FilePane.init([])
      state = %{state | current_cursor: 0}

      {new_state, []} = FilePane.update(:move_up, state)

      assert new_state.current_cursor == 0
    end
  end

  describe "update/2 - enter_dir" do
    test "enters directory when cursor is on directory" do
      state = FilePane.init([])

      # Find a directory in current entries
      dir_index = Enum.find_index(state.current_entries, &(&1.type == :directory))

      if dir_index do
        state = %{state | current_cursor: dir_index}
        dir_entry = Enum.at(state.current_entries, dir_index)

        {new_state, []} = FilePane.update(:enter_dir, state)

        assert new_state.current_path == dir_entry.path
        assert new_state.current_cursor == 0
        assert new_state.parent_entries == state.current_entries
      end
    end

    test "does nothing when cursor is on file" do
      state = FilePane.init([])

      # Find a file in current entries
      file_index = Enum.find_index(state.current_entries, &(&1.type == :file))

      if file_index do
        state = %{state | current_cursor: file_index}
        original_path = state.current_path

        {new_state, []} = FilePane.update(:enter_dir, state)

        assert new_state.current_path == original_path
      end
    end
  end

  describe "update/2 - parent_dir" do
    test "navigates to parent directory" do
      state = FilePane.init([])

      # First enter a subdirectory
      dir_index = Enum.find_index(state.current_entries, &(&1.type == :directory))

      if dir_index do
        state = %{state | current_cursor: dir_index}
        original_path = state.current_path
        {state, []} = FilePane.update(:enter_dir, state)

        # Now go back to parent
        {new_state, []} = FilePane.update(:parent_dir, state)

        assert new_state.current_path == original_path
      end
    end

    test "does nothing at root directory" do
      # This test assumes we're not at root, which is true for our test setup
      # In a real scenario at /, parent_dir should not change the path
      state = FilePane.init([])

      # Try to go to parent many times until we can't anymore
      final_state =
        Enum.reduce(1..100, state, fn _, acc ->
          {new_state, []} = FilePane.update(:parent_dir, acc)
          new_state
        end)

      # We should have stopped at some point (root)
      assert final_state.current_path == "/"
    end
  end

  describe "update/2 - quit" do
    test "returns quit command" do
      state = FilePane.init([])

      {new_state, [:quit]} = FilePane.update(:quit, state)

      assert new_state == state
    end
  end

  describe "update/2 - resize" do
    test "updates terminal dimensions" do
      state = FilePane.init([])
      assert state.terminal_width == 80
      assert state.terminal_height == 24

      {new_state, []} = FilePane.update({:resize, 120, 40}, state)

      assert new_state.terminal_width == 120
      assert new_state.terminal_height == 40
    end

    test "preserves other state when resizing" do
      state = FilePane.init([])
      original_path = state.current_path
      original_cursor = state.current_cursor

      {new_state, []} = FilePane.update({:resize, 100, 30}, state)

      assert new_state.current_path == original_path
      assert new_state.current_cursor == original_cursor
    end
  end

  describe "view/1" do
    test "renders a view tree without error" do
      state = FilePane.init([])
      view = FilePane.view(state)

      # View should return a RenderNode
      assert %TermUI.Component.RenderNode{} = view
      assert view.type == :stack
      assert view.direction == :vertical
    end

    test "view contains current path in status bar" do
      state = FilePane.init([])
      view = FilePane.view(state)

      view_string = inspect(view)
      assert view_string =~ state.current_path
    end

    test "view renders with different cursor positions" do
      state = FilePane.init([])

      # Test at different cursor positions
      for cursor <- 0..min(2, length(state.current_entries) - 1) do
        state = %{state | current_cursor: cursor}
        view = FilePane.view(state)

        assert %TermUI.Component.RenderNode{} = view
      end
    end
  end
end
