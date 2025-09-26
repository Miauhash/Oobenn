#!/bin/bash

# install_oobenn_wsl.sh - Instalador Corrigido para WSL
# Versão simplificada e testada

echo "========================================"
echo " INSTALADOR OOBENN - WSL/Windows"
echo "========================================"

# Cores
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m'

log() { echo -e "${GREEN}[INFO]${NC} $1"; }
error() { echo -e "${RED}[ERRO]${NC} $1"; }
warning() { echo -e "${YELLOW}[AVISO]${NC} $1"; }

# Configurações para WSL
PROJECT_DIR="/var/www/html/oobenn"
DB_NAME="oobenn_db"
DB_USER="oobenn_user"
DB_PASS="oobenn_password123" # Senha fixa para simplificar

# Função segura para verificar comandos
check_command() {
    if ! command -v $1 &> /dev/null; then
        error "Comando $1 não encontrado"
        return 1
    fi
    return 0
}

# Verificar se estamos no WSL
if ! grep -qi "microsoft" /proc/version &> /dev/null; then
    warning "Parece que você não está no WSL. Algumas configurações podem precisar de ajuste."
fi

# Instalar dependências básicas
install_dependencies() {
    log "Atualizando sistema e instalando dependências..."
    
    apt update
    apt upgrade -y
    
    # Dependências essenciais
    apt install -y \
        curl wget git unzip zip \
        apache2 \
        php php-cli php-common php-mysql php-pdo \
        php-gd php-curl php-mbstring php-xml php-zip php-json \
        mysql-server mysql-client
    
    log "Dependências instaladas"
}

# Configurar MySQL
setup_mysql() {
    log "Configurando MySQL..."
    
    # Iniciar MySQL
    systemctl start mysql
    systemctl enable mysql
    
    # Criar database e usuário
    mysql -e "CREATE DATABASE IF NOT EXISTS $DB_NAME;"
    mysql -e "CREATE USER IF NOT EXISTS '$DB_USER'@'localhost' IDENTIFIED BY '$DB_PASS';"
    mysql -e "GRANT ALL PRIVILEGES ON $DB_NAME.* TO '$DB_USER'@'localhost';"
    mysql -e "FLUSH PRIVILEGES;"
    
    log "MySQL configurado"
}

# Configurar Apache
setup_apache() {
    log "Configurando Apache..."
    
    # Habilitar módulos
    a2enmod rewrite
    a2enmod headers
    
    # Iniciar Apache
    systemctl start apache2
    systemctl enable apache2
    
    log "Apache configurado"
}

# Baixar e configurar projeto
setup_project() {
    log "Configurando projeto Oobenn..."
    
    # Criar diretório
    mkdir -p $PROJECT_DIR
    cd $PROJECT_DIR
    
    # Baixar do GitHub
    if [ -d ".git" ]; then
        git pull
    else
        git clone https://github.com/Miauhash/Oobenn.git .
    fi
    
    # Criar diretórios necessários
    mkdir -p uploads assets/cache logs
    chmod 755 uploads assets/cache logs
    
    log "Projeto configurado"
}

# Criar arquivos de configuração
create_configs() {
    log "Criando arquivos de configuração..."
    
    # .htaccess simplificado
    cat > $PROJECT_DIR/.htaccess << 'EOF'
RewriteEngine On
RewriteBase /

# Segurança básica
Options -Indexes

# URL amigáveis
RewriteCond %{REQUEST_FILENAME} !-f
RewriteCond %{REQUEST_FILENAME} !-d
RewriteRule ^(.*)$ index.php?url=$1 [QSA,L]

# Headers de segurança
<IfModule mod_headers.c>
    Header set X-Content-Type-Options nosniff
    Header set X-Frame-Options DENY
</IfModule>
EOF

    # Configuração de banco simplificada
    mkdir -p $PROJECT_DIR/config
    
    cat > $PROJECT_DIR/config/database.php << EOF
<?php
// Configuração simplificada para MySQL
\$db_config = [
    'host' => 'localhost',
    'dbname' => '$DB_NAME',
    'username' => '$DB_USER',
    'password' => '$DB_PASS',
    'charset' => 'utf8mb4'
];

try {
    \$pdo = new PDO(
        "mysql:host={\$db_config['host']};dbname={\$db_config['dbname']};charset={\$db_config['charset']}",
        \$db_config['username'],
        \$db_config['password'],
        [
            PDO::ATTR_ERRMODE => PDO::ERRMODE_EXCEPTION,
            PDO::ATTR_DEFAULT_FETCH_MODE => PDO::FETCH_ASSOC
        ]
    );
} catch (PDOException \$e) {
    die("Erro de conexão: " . \$e->getMessage());
}
?>
EOF

    log "Configurações criadas"
}

# Testar instalação
test_installation() {
    log "Testando instalação..."
    
    # Testar Apache
    if systemctl is-active --quiet apache2; then
        log "✓ Apache está rodando"
    else
        error "✗ Apache não está rodando"
    fi
    
    # Testar MySQL
    if systemctl is-active --quiet mysql; then
        log "✓ MySQL está rodando"
    else
        error "✗ MySQL não está rodando"
    fi
    
    # Testar PHP
    php -v > /dev/null 2>&1 && log "✓ PHP funcionando" || error "✗ PHP com problemas"
    
    # Testar acesso ao projeto
    if [ -f "$PROJECT_DIR/index.php" ]; then
        log "✓ Arquivos do projeto encontrados"
    else
        error "✗ Arquivos do projeto não encontrados"
    fi
}

# Função principal simplificada
main() {
    echo "Iniciando instalação simplificada para WSL..."
    
    # Verificar se é root (necessário no WSL)
    if [ "$EUID" -ne 0 ]; then
        error "Este script precisa ser executado como root no WSL"
        echo "Execute: sudo ./install_oobenn_wsl.sh"
        exit 1
    fi
    
    # Instalar dependências
    install_dependencies
    
    # Configurar serviços
    setup_mysql
    setup_apache
    
    # Configurar projeto
    setup_project
    create_configs
    
    # Testar
    test_installation
    
    # Resultado final
    echo ""
    echo "========================================"
    echo "🎉 INSTALAÇÃO CONCLUÍDA!"
    echo "========================================"
    echo ""
    echo "📁 Diretório: $PROJECT_DIR"
    echo "🌐 URL: http://localhost/oobenn"
    echo "🔐 Database: $DB_NAME"
    echo "👤 Usuário: $DB_USER"
    echo "🔒 Senha: $DB_PASS"
    echo ""
    echo "🚀 Próximos passos:"
    echo "1. Acesse http://localhost/oobenn no navegador"
    echo "2. Configure as tabelas do banco de dados"
    echo "3. Ajuste as configurações conforme necessário"
    echo ""
}

# Executar
main