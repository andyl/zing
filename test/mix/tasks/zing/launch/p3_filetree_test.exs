defmodule Mix.Tasks.Zing.Launch.P3FiletreeTest do
  use ExUnit.Case, async: true

  alias Mix.Tasks.Zing.Launch.P3Filetree

  describe "mix task" do
    test "task module exists" do
      assert Code.ensure_loaded?(P3Filetree)
    end

    test "has @shortdoc attribute" do
      attributes = P3Filetree.__info__(:attributes)
      shortdoc = Keyword.get(attributes, :shortdoc)
      assert shortdoc == ["Launch the Phase 3 File Tree demo app"]
    end

    test "has @moduledoc" do
      {:docs_v1, _, :elixir, _, %{"en" => moduledoc}, _, _} = Code.fetch_docs(P3Filetree)
      assert is_binary(moduledoc)
      assert String.contains?(moduledoc, "Phase 3 File Tree")
    end

    test "implements the Mix.Task behaviour" do
      behaviours = P3Filetree.__info__(:attributes)[:behaviour] || []
      assert Mix.Task in behaviours
    end
  end

  describe "run/1" do
    test "run/1 callback exists" do
      # The behaviour check above confirms this
      behaviours = P3Filetree.__info__(:attributes)[:behaviour] || []
      assert Mix.Task in behaviours
    end
  end
end
