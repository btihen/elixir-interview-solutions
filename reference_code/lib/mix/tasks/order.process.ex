defmodule Mix.Tasks.Order.Process do
  @moduledoc """
  Mix task to process orders from the command line.

  This demonstrates how to extend the system with CLI-based data ingestion.

  ## Usage

      # Process a single order
      mix order.process --id ORDER-123 --customer CUST-456 --items "PROD-1:2:29.99,PROD-2:1:49.99" --total 109.97

      # Process from JSON string
      mix order.process --json '{"id":"ORDER-123","customer_id":"CUST-456","items":[{"product_id":"PROD-1","quantity":2,"price":29.99}],"total":59.98}'

      # Process from file
      mix order.process --file orders.json

  ## Examples

      # Simple order
      mix order.process --id ORDER-001 --customer CUST-123 --items "PROD-1:2:29.99" --total 59.98

      # Multiple items
      mix order.process --id ORDER-002 --customer CUST-456 --items "PROD-1:1:29.99,PROD-2:2:49.99" --total 129.97

      # From JSON file
      echo '{"id":"ORDER-003","customer_id":"CUST-789","items":[{"product_id":"PROD-1","quantity":1,"price":29.99}],"total":29.99}' > order.json
      mix order.process --file order.json

  ## Integration Points

  This task demonstrates extensibility for:
  - CLI-based order submission
  - Batch processing from files
  - Integration with external systems via file drops
  - Scheduled job execution (combine with cron/Oban)

  For production use, consider:
  - Broadway for file watching and processing
  - Oban for scheduled/queued processing
  - RabbitMQ for distributed work queues
  """

  use Mix.Task

  @shortdoc "Process orders from command line"

  @switches [
    id: :string,
    customer: :string,
    items: :string,
    total: :float,
    json: :string,
    file: :string,
    help: :boolean
  ]

  @aliases [
    i: :id,
    c: :customer,
    t: :total,
    j: :json,
    f: :file,
    h: :help
  ]

  @impl Mix.Task
  def run(args) do
    {opts, _, _} = OptionParser.parse(args, switches: @switches, aliases: @aliases)

    if opts[:help] do
      print_help()
    else
      # Start the application to ensure all processes are running
      Mix.Task.run("app.start")

      case process_order(opts) do
        {:ok, order} ->
          Mix.shell().info("✓ Order #{order.id} submitted successfully")
          Mix.shell().info("  Status: #{order.status}")
          Mix.shell().info("  Customer: #{order.customer_id}")
          Mix.shell().info("  Total: $#{order.total}")
          Mix.shell().info("\nUse `OrderProcessing.await_order(\"#{order.id}\")` to wait for completion")

        {:error, reason} ->
          Mix.shell().error("✗ Failed to process order: #{inspect(reason)}")
          exit({:shutdown, 1})
      end
    end
  end

  defp process_order(opts) do
    cond do
      opts[:file] ->
        process_from_file(opts[:file])

      opts[:json] ->
        process_from_json(opts[:json])

      opts[:id] && opts[:customer] && opts[:items] && opts[:total] ->
        process_from_args(opts)

      true ->
        Mix.shell().error("Invalid arguments. Use --help for usage information.")
        exit({:shutdown, 1})
    end
  end

  defp process_from_file(file_path) do
    case File.read(file_path) do
      {:ok, content} ->
        case Jason.decode(content) do
          {:ok, order_data} ->
            OrderProcessing.process_order(order_data)

          {:error, reason} ->
            {:error, "Invalid JSON: #{inspect(reason)}"}
        end

      {:error, reason} ->
        {:error, "Cannot read file: #{inspect(reason)}"}
    end
  end

  defp process_from_json(json_string) do
    case Jason.decode(json_string) do
      {:ok, order_data} ->
        OrderProcessing.process_order(order_data)

      {:error, reason} ->
        {:error, "Invalid JSON: #{inspect(reason)}"}
    end
  end

  defp process_from_args(opts) do
    order_data = %{
      id: opts[:id],
      customer_id: opts[:customer],
      items: parse_items(opts[:items]),
      total: opts[:total]
    }

    OrderProcessing.process_order(order_data)
  end

  defp parse_items(items_string) do
    items_string
    |> String.split(",")
    |> Enum.map(fn item ->
      case String.split(item, ":") do
        [product_id, quantity, price] ->
          %{
            product_id: product_id,
            quantity: String.to_integer(quantity),
            price: String.to_float(price)
          }

        _ ->
          Mix.shell().error("Invalid item format: #{item}")
          Mix.shell().error("Expected format: PRODUCT_ID:QUANTITY:PRICE")
          exit({:shutdown, 1})
      end
    end)
  end

  defp print_help do
    Mix.shell().info("""
    Mix task to process orders from the command line.

    USAGE:
        mix order.process [OPTIONS]

    OPTIONS:
        --id, -i          Order ID (required for CLI mode)
        --customer, -c    Customer ID (required for CLI mode)
        --items           Items in format "PROD:QTY:PRICE,PROD:QTY:PRICE"
        --total, -t       Order total (required for CLI mode)
        --json, -j        Process order from JSON string
        --file, -f        Process order from JSON file
        --help, -h        Show this help message

    EXAMPLES:
        # Process a single order
        mix order.process --id ORDER-123 --customer CUST-456 \\
          --items "PROD-1:2:29.99,PROD-2:1:49.99" --total 109.97

        # Process from JSON string
        mix order.process --json '{"id":"ORDER-123","customer_id":"CUST-456","items":[{"product_id":"PROD-1","quantity":2,"price":29.99}],"total":59.98}'

        # Process from file
        mix order.process --file orders.json

    INTEGRATION:
        This task demonstrates extensibility for:
        - CLI-based order submission
        - Batch processing from files
        - Integration with external systems
        - Scheduled job execution

        For production, consider:
        - Broadway for file watching
        - Oban for job queuing
        - RabbitMQ for distributed queues
    """)
  end
end
