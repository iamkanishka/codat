defmodule Codat.Accounting.Suppliers do
  @moduledoc "Read and write accounting suppliers (creditors / vendors)."

  use Codat.API,
    base_path: "/companies/:company_id/connections/:connection_id/push/suppliers",
    list_path: "/companies/:company_id/data/suppliers",
    data_type: "suppliers",
    supports: [
      :list,
      :get,
      :create,
      :update,
      :delete,
      :get_create_model,
      :get_update_model,
      :stream,
      :fetch_all
    ]
end
