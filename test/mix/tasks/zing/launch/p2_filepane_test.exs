defmodule Mix.Tasks.Zing.Launch.P2FilepaneTest do
  use ExUnit.Case, async: true

  alias Mix.Tasks.Zing.Launch.P2Filepane

  describe "mix task" do
    test "task module exists" do
      assert Code.ensure_loaded?(P2Filepane)
    end

    test "has @shortdoc attribute" do
      attributes = P2Filepane.__info__(:attributes)
      shortdoc = Keyword.get(attributes, :shortdoc)
      assert shortdoc == ["Launch the Phase 2 File Pane demo app"]
    end

    test "has @moduledoc" do
      {:docs_v1, _, :elixir, _, %{"en" => moduledoc}, _, _} = Code.fetch_docs(P2Filepane)
      assert is_binary(moduledoc)
      assert String.contains?(moduledoc, "Phase 2 File Pane")
    end

    test "implements the Mix.Task behaviour" do
      behaviours = P2Filepane.__info__(:attributes)[:behaviour] || []
      assert Mix.Task in behaviours
    end
  end

  describe "run/1" do
    test "run/1 callback exists" do
      # We can't actually run this in tests as it would block,
      # but we can verify the task module implements Mix.Task which requires run/1
      # The behaviour check above confirms this
      behaviours = P2Filepane.__info__(:attributes)[:behaviour] || []
      assert Mix.Task in behaviours
    end
  end
end
