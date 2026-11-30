# Who gets notified
resource "azurerm_monitor_action_group" "ops" {
  name                = "ag-${var.prefix}"
  resource_group_name = azurerm_resource_group.rg.name
  short_name          = "cloudops"
  tags                = var.tags

  email_receiver {
    name                    = "owner-email"
    email_address           = var.alert_email
    use_common_alert_schema = true
  }
}

# Alert 1: CPU above 80% on average over 5 minutes
resource "azurerm_monitor_metric_alert" "cpu_high" {
  name                = "alert-cpu-high-${var.prefix}"
  resource_group_name = azurerm_resource_group.rg.name
  scopes              = [azurerm_linux_virtual_machine.vm.id]
  description         = "Average CPU above 80% for 5 minutes"
  severity            = 2
  frequency           = "PT1M"
  window_size         = "PT5M"
  tags                = var.tags

  criteria {
    metric_namespace = "Microsoft.Compute/virtualMachines"
    metric_name      = "Percentage CPU"
    aggregation      = "Average"
    operator         = "GreaterThan"
    threshold        = 80
  }

  action {
    action_group_id = azurerm_monitor_action_group.ops.id
  }
}

# Alert 2: available memory running low
resource "azurerm_monitor_metric_alert" "memory_low" {
  name                = "alert-memory-low-${var.prefix}"
  resource_group_name = azurerm_resource_group.rg.name
  scopes              = [azurerm_linux_virtual_machine.vm.id]
  description         = "Available memory below threshold for 5 minutes"
  severity            = 2
  frequency           = "PT1M"
  window_size         = "PT5M"
  tags                = var.tags

  criteria {
    metric_namespace = "Microsoft.Compute/virtualMachines"
    metric_name      = "Available Memory Bytes"
    aggregation      = "Average"
    operator         = "LessThan"
    threshold        = var.low_memory_bytes
  }

  action {
    action_group_id = azurerm_monitor_action_group.ops.id
  }
}

# Least privilege: the VM may write blobs to the reports container only
resource "azurerm_role_assignment" "vm_reports_writer" {
  scope                = azurerm_storage_container.reports.id
  role_definition_name = "Storage Blob Data Contributor"
  principal_id         = azurerm_linux_virtual_machine.vm.identity[0].principal_id
}
