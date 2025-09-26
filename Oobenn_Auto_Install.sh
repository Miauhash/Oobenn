#!/bin/bash

echo "================================================"
echo " INSTALADOR AUTOMÁTICO OOBENN - 100% AUTO"
echo "================================================"

# Cores
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m'

log() { echo -e "${GREEN}[✓]${NC} $1"; }
error() { echo -e "${RED}[✗]${NC} $1"; }

# Configurações
SITE_URL="http://localhost/oobenn"
PROJECT_DIR="/var/www/html/oobenn"
DB_NAME="oobenn_db"
DB_USER="oobenn_user"
DB_PASS="oobenn_password123"

# Função para instalar dependências
install_dependencies() {
    log "Instalando dependências do sistema..."
    apt update && apt upgrade -y
    apt install -y apache2 php php-mysql php-gd php-curl php-mbstring php-xml php-zip mysql-server git
}

# Função para configurar MySQL
setup_mysql() {
    log "Configurando MySQL..."
    
    # Iniciar MySQL
    systemctl start mysql
    systemctl enable mysql
    
    # Criar database e usuário
    mysql -e "DROP DATABASE IF EXISTS $DB_NAME;"
    mysql -e "CREATE DATABASE $DB_NAME CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;"
    mysql -e "DROP USER IF EXISTS '$DB_USER'@'localhost';"
    mysql -e "CREATE USER '$DB_USER'@'localhost' IDENTIFIED BY '$DB_PASS';"
    mysql -e "GRANT ALL PRIVILEGES ON $DB_NAME.* TO '$DB_USER'@'localhost';"
    mysql -e "FLUSH PRIVILEGES;"
}

# Função para baixar e configurar o Oobenn
setup_oobenn() {
    log "Configurando Oobenn..."
    
    # Limpar instalação anterior
    rm -rf $PROJECT_DIR
    
    # Baixar código
    git clone https://github.com/Miauhash/Oobenn.git $PROJECT_DIR
    
    # Criar arquivo de configuração AUTOMÁTICO
    cat > $PROJECT_DIR/functions/config.php << EOF
<?php
// Configuração Automática - Gerada pelo Script
define('DB_SERVER', 'localhost');
define('DB_USERNAME', '$DB_USER');
define('DB_PASSWORD', '$DB_PASS');
define('DB_DATABASE', '$DB_NAME');

// Conexão com banco
\$db = mysqli_connect(DB_SERVER, DB_USERNAME, DB_PASSWORD, DB_DATABASE);
if (!\$db) die("Connection failed: " . mysqli_connect_error());

// Configurações de charset
mysqli_set_charset(\$db, "utf8mb4");

// Configurações do site
\$base_url = '$SITE_URL';
\$DocumentRoot = \$_SERVER['DOCUMENT_ROOT'];
\$purchase = 'Free';

// Paths importantes
\$imagePath = \$DocumentRoot.'/oobenn/uploads/images/';
\$avatarPath = \$DocumentRoot.'/oobenn/uploads/avatar/';
\$coverPath = \$DocumentRoot.'/oobenn/uploads/cover/';

error_reporting(0);
?>
EOF

    # Criar .htaccess automático
    cat > $PROJECT_DIR/.htaccess << 'EOF'
RewriteEngine On
RewriteBase /oobenn/

# Security
Options -Indexes

# API routes
RewriteRule ^api/([a-zA-Z0-9_-]+)/([a-zA-Z0-9_-]+)$ api.php?type=$1&action=$2 [QSA,L]

# Profile routes
RewriteRule ^@([a-zA-Z0-9_-]+)$ profile.php?username=$1 [L]
RewriteRule ^@([a-zA-Z0-9_-]+)/([a-zA-Z0-9_-]+)$ profile.php?username=$1&tab=$2 [L]

# Default routing
RewriteCond %{REQUEST_FILENAME} !-f
RewriteCond %{REQUEST_FILENAME} !-d
RewriteRule ^(.*)$ index.php?url=$1 [QSA,L]
EOF
}

# Função para criar estrutura do banco AUTOMATICAMENTE
create_database_structure() {
    log "Criando estrutura do banco de dados..."
    
    mysql -u $DB_USER -p$DB_PASS $DB_NAME << 'EOF'
-- Estrutura completa do Oobenn (versão simplificada)
CREATE TABLE users (
    id INT AUTO_INCREMENT PRIMARY KEY,
    username VARCHAR(50) UNIQUE NOT NULL,
    email VARCHAR(100) UNIQUE NOT NULL,
    password VARCHAR(255) NOT NULL,
    first_name VARCHAR(50),
    last_name VARCHAR(50),
    avatar VARCHAR(255) DEFAULT 'upload/avatar/default.png',
    cover VARCHAR(255) DEFAULT 'upload/cover/default.jpg',
    gender ENUM('male','female') DEFAULT 'male',
    verified TINYINT DEFAULT 1,
    active TINYINT DEFAULT 1,
    created_at DATETIME DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE posts (
    id INT AUTO_INCREMENT PRIMARY KEY,
    user_id INT NOT NULL,
    post_text TEXT,
    image VARCHAR(255),
    video VARCHAR(255),
    time DATETIME DEFAULT CURRENT_TIMESTAMP,
    likes_count INT DEFAULT 0,
    comments_count INT DEFAULT 0,
    shares_count INT DEFAULT 0
);

CREATE TABLE likes (
    id INT AUTO_INCREMENT PRIMARY KEY,
    user_id INT NOT NULL,
    post_id INT NOT NULL,
    time DATETIME DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE comments (
    id INT AUTO_INCREMENT PRIMARY KEY,
    user_id INT NOT NULL,
    post_id INT NOT NULL,
    text TEXT NOT NULL,
    time DATETIME DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE followers (
    id INT AUTO_INCREMENT PRIMARY KEY,
    follower_id INT NOT NULL,
    following_id INT NOT NULL,
    time DATETIME DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE messages (
    id INT AUTO_INCREMENT PRIMARY KEY,
    from_id INT NOT NULL,
    to_id INT NOT NULL,
    text TEXT NOT NULL,
    seen TINYINT DEFAULT 0,
    time DATETIME DEFAULT CURRENT_TIMESTAMP
);

-- Inserir usuário admin padrão (senha: password)
INSERT INTO users (username, email, password, first_name, last_name, verified) 
VALUES ('admin', 'admin@localhost.com', '$2y$10$92IXUNpkjO0rOQ5byMi.Ye4oKoEa3Ro9llC/.og/at2.uheWG/igi', 'Admin', 'User', 1);

-- Inserir alguns posts de exemplo
INSERT INTO posts (user_id, post_text, image) VALUES 
(1, 'Bem-vindo ao Oobenn! Esta é a primeira postagem.', 'uploads/images/welcome.jpg'),
(1, 'Explore nossa rede social e conecte-se com amigos!', 'uploads/images/explore.jpg');

-- Inserir alguns seguidores de exemplo
INSERT INTO followers (follower_id, following_id) VALUES (1, 1);

EOF
}

# Função para configurar permissões e serviços
setup_permissions() {
    log "Configurando permissões..."
    
    # Criar diretórios necessários
    mkdir -p $PROJECT_DIR/uploads/{images,avatar,cover,video,audio}
    mkdir -p $PROJECT_DIR/assets/cache
    mkdir -p $PROJECT_DIR/logs
    
    # Permissões
    chmod -R 755 $PROJECT_DIR
    chmod -R 777 $PROJECT_DIR/uploads
    chmod -R 777 $PROJECT_DIR/assets/cache
    chown -R www-data:www-data $PROJECT_DIR
    
    # Configurar Apache
    systemctl start apache2
    systemctl enable apache2
    a2enmod rewrite
    systemctl restart apache2
}

# Função para remover a pasta de instalação (para evitar conflitos)
remove_install_folder() {
    log "Removendo pasta de instalação manual..."
    rm -rf $PROJECT_DIR/install
    rm -rf $PROJECT_DIR/install.php
}

# Função para criar página de boas-vindas personalizada
create_welcome_page() {
    log "Criando página de boas-vindas..."
    
    cat > $PROJECT_DIR/welcome.html << EOF
<!DOCTYPE html>
<html>
<head>
    <title>Oobenn - Instalado com Sucesso!</title>
    <style>
        body { font-family: Arial, sans-serif; text-align: center; padding: 50px; }
        .success { color: #4CAF50; font-size: 24px; }
        .info { background: #f4f4f4; padding: 20px; margin: 20px auto; max-width: 600px; }
    </style>
</head>
<body>
    <div class="success">🎉 Oobenn Instalado com Sucesso!</div>
    
    <div class="info">
        <h3>Suas credenciais:</h3>
        <p><strong>URL:</strong> <a href="$SITE_URL">$SITE_URL</a></p>
        <p><strong>Admin Login:</strong> admin / password</p>
        <p><strong>Database:</strong> $DB_NAME</p>
    </div>
    
    <div class="info">
        <h3>Próximos passos:</h3>
        <p>1. <a href="$SITE_URL">Acesse sua rede social</a></p>
        <p>2. Faça login com admin/password</p>
        <p>3. Configure suas preferências</p>
    </div>
</body>
</html>
EOF
}

# Função principal
main() {
    echo "Iniciando instalação 100% automática..."
    echo "Esta instalação não requer configuração manual!"
    echo ""
    
    # Verificar se é root
    if [ "$EUID" -ne 0 ]; then
        error "Execute como root: sudo ./Oobenn_Auto_Install.sh"
        exit 1
    fi
    
    # Executar todos os passos
    install_dependencies
    setup_mysql
    setup_oobenn
    create_database_structure
    setup_permissions
    remove_install_folder
    create_welcome_page
    
    # Testes finais
    log "Verificando instalação..."
    if curl -s http://localhost/oobenn/ | grep -q "html"; then
        echo ""
        echo "================================================"
        echo "🎉 INSTALAÇÃO CONCLUÍDA COM SUCESSO!"
        echo "================================================"
        echo ""
        echo "🌐 Sua rede social está ONLINE em:"
        echo "   $SITE_URL"
        echo ""
        echo "🔐 Credenciais de acesso:"
        echo "   Usuário: admin"
        echo "   Senha: password"
        echo ""
        echo "📊 Banco de dados:"
        echo "   Database: $DB_NAME"
        echo "   Usuário: $DB_USER"
        echo ""
        echo "🚀 Acesse agora e comece a usar!"
        echo ""
    else
        error "Houve um problema na instalação."
        echo "Verifique os logs: tail -f /var/log/apache2/error.log"
    fi
}

# Executar instalação
main