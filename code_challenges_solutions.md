# Solutions

## Challenge 1: Refactor Nested Conditionals

```elixir
defmodule UserRegistration do
  def register(%{email: email}) when email in [nil, ""], do: {:error, :missing_email}

  def register(%{email: email, age: age, admin: admin}) when age >= 18 do
    validate_email(email, age, role(admin))
  end

  def register(_), do: {:error, :underage}

  defp validate_email(email, age, role) do
    case String.contains?(email, "@") do
      true -> {:ok, %{email: email, age: age, role: role}}
      false -> {:error, :invalid_email}
    end
  end

  defp role(true), do: :admin
  defp role(_), do: :user
end
```

**What to look for:**

- Multi-clause functions with pattern matching + guards — zero `if/else`
- `case` for string validation (can't be expressed as a guard)
- `role/1` using boolean pattern matching
- Flat structure, no nesting

---

## Challenge 2: First-Match Strategy Pattern

```elixir
def resolve(product_code, warehouses) do
  with :no_match <- try_exact(product_code, warehouses),
       :no_match <- try_prefix(product_code, warehouses),
       :no_match <- try_default_zone(warehouses) do
    {:error, :not_found}
  end
end
```

**What to look for:**

- **Pessimistic `with`** — each clause matches `:no_match` to continue; `{:ok, location}` doesn't match the pattern and is returned immediately
- Understanding that `with` returns the first non-matching value
- No nested `case`/`cond`
- The entire solution is 5 lines

---

## Challenge 3: Memory-Efficient Data Transformation

```elixir
defmodule TransactionProcessor do
  def process(raw_transactions) do
    raw_transactions
    |> Stream.map(fn %{"id" => id, "amount" => amt, "currency" => cur, "status" => status} ->
      %{id: id, amount: normalize_amount(amt, cur), status: status}
    end)
    |> Stream.filter(fn %{status: status} -> status in ["completed", "refunded"] end)
    |> Enum.into(%{}, fn %{id: id} = txn -> {id, txn} end)
  end

  defp normalize_amount(amount, "CHF"), do: amount
  defp normalize_amount(amount, "EUR"), do: round(amount * 1.08)
  defp normalize_amount(amount, _), do: amount
end
```

**What to look for:**

- `Stream.map/2` and `Stream.filter/2` instead of `Enum` — lazy, no intermediate lists
- Only the final `Enum.into/3` materializes the result in a single pass
- The pipeline structure stays nearly identical — only the module names change
- Understanding that `Stream` composes transformations without allocating intermediate collections

**Why the original is wasteful:**

1. `Enum.map` → allocates a full list of 10M normalized records
2. `Enum.filter` → allocates another list (subset, but still traverses all 10M)
3. `Enum.into` → finally builds the map
4. With `Stream`: one pass, zero intermediate lists — only the final map is allocated
