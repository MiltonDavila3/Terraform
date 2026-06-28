terraform {
  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "~> 3.0"
    }
  }
}

provider "azurerm" {
  features {}
}

# 1. Grupo de Recursos
resource "azurerm_resource_group" "rg" {
  name     = "TechUStart-RG-v4"
  location = var.azure_region
}

# 2. Red Básica (Red Virtual, Subred e IP Pública)
resource "azurerm_virtual_network" "vnet" {
  name                = "techustart-vnet"
  address_space       = ["10.0.0.0/16"]
  location            = azurerm_resource_group.rg.location
  resource_group_name = azurerm_resource_group.rg.name
}

resource "azurerm_subnet" "subnet" {
  name                 = "techustart-subnet"
  resource_group_name  = azurerm_resource_group.rg.name
  virtual_network_name = azurerm_virtual_network.vnet.name
  address_prefixes     = ["10.0.1.0/24"]
}

resource "azurerm_public_ip" "public_ip" {
  name                = "techustart-ip"
  location            = azurerm_resource_group.rg.location
  resource_group_name = azurerm_resource_group.rg.name
  allocation_method   = "Static"
  sku                 = "Standard"
}

# 3. Grupo de Seguridad (Abrir puerto 80)
resource "azurerm_network_security_group" "nsg" {
  name                = "techustart-nsg"
  location            = azurerm_resource_group.rg.location
  resource_group_name = azurerm_resource_group.rg.name

  security_rule {
    name                       = "HTTP"
    priority                   = 1001
    direction                  = "Inbound"
    access                     = "Allow"
    protocol                   = "Tcp"
    source_port_range          = "*"
    destination_port_range     = "80"
    source_address_prefix      = "*"
    destination_address_prefix = "*"
  }
}

# 4. Interfaz de Red
resource "azurerm_network_interface" "nic" {
  name                = "techustart-nic"
  location            = azurerm_resource_group.rg.location
  resource_group_name = azurerm_resource_group.rg.name

  ip_configuration {
    name                          = "internal"
    subnet_id                     = azurerm_subnet.subnet.id
    private_ip_address_allocation = "Dynamic"
    public_ip_address_id          = azurerm_public_ip.public_ip.id
  }
}

# Asociar el Grupo de Seguridad a la Interfaz de red
resource "azurerm_network_interface_security_group_association" "example" {
  network_interface_id      = azurerm_network_interface.nic.id
  network_security_group_id = azurerm_network_security_group.nsg.id
}

# 5. Máquina Virtual Linux con Apache
resource "azurerm_linux_virtual_machine" "vm" {
  name                = "TechUStart-VM"
  resource_group_name = azurerm_resource_group.rg.name
  location            = azurerm_resource_group.rg.location
  size                = var.tamano_vm
  admin_username      = "adminuser"
  
  # Credenciales básicas con contraseña (para facilitar tu primera vez)
  disable_password_authentication = false
  admin_password                  = "P@ssw0rdTechUStart2026!" # ¡Cámbiala si quieres!

  network_interface_ids = [azurerm_network_interface.nic.id]

  os_disk {
    caching              = "ReadWrite"
    storage_account_type = "Standard_LRS"
  }

  source_image_reference {
    publisher = "Canonical"
    offer     = "0001-com-ubuntu-server-jammy"
    sku       = "22_04-lts"
    version   = "latest"
  }

  # Script Bash en Base64 para instalar Apache
  custom_data = base64encode(<<-EOF
              #!/bin/bash
              sudo apt update
              sudo apt install apache2 -y
              EOF
  )
}

# 6. Output: Imprimir la IP Pública
output "direccion_ip_publica" {
  value = azurerm_public_ip.public_ip.ip_address
}