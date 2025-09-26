#!/bin/bash

# install_oobenn.sh - Instalador Automático do Oobenn
# Autor: Assistente
# Data: $(date)

echo "=========================================="
echo " INSTALADOR OOBENN - Instagram Clone"
echo "=========================================="

# Cores para output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m'

# Função para log
log() {
    echo -e "${GREEN}[INFO]${NC} $1"
}

error() {
    echo -e "${RED}[ERRO]${NC} $1"
}

warning() {
    echo -e "${YELLOW}[AVISO]${NC} $1"
}

# Verificar se é root
if [ "$EUID" -eq 0 ]; then
    error "Não execute como root. Use um usuário normal."
    exit 1
fi

# Verificar dependências
log "Verificando dependências do sistema..."

check_dependency() {
    if ! command -v $1 &> /dev/null; then
        error "$1 não encontrado. Instale primeiro."
        exit 1
    fi
}

check_dependency "php"
check_dependency "mysql"
check_dependency "apache2" || check_dependency "nginx"

# Configurações
PROJECT_DIR="/var/www/html/oobenn"
DB_NAME="oobenn_db"
DB_USER="oobenn_user"
DB_PASS=$(openssl rand -base64 12)

log "Configurando diretório do projeto..."
sudo mkdir -p $PROJECT_DIR
sudo chown -R $USER:$USER $PROJECT_DIR

# Copiar arquivos do GitHub
log "Baixando e configurando arquivos do Oobenn..."
git clone https://github.com/Miauhash/Oobenn.git $PROJECT_DIR

# Criar arquivo .htaccess atualizado
log "Criando arquivo .htaccess otimizado..."

cat > $PROJECT_DIR/.htaccess << 'EOF'
RewriteEngine On
RewriteBase /

# Segurança - Proteção contra acesso direto a arquivos
<Files ~ "\.(env|json|config.js|md|gitignore|gitattributes|lock)$">
    Order allow,deny
    Deny from all
</Files>

# Proteção de diretórios
Options -Indexes

# Rewrite rules para URLs amigáveis
RewriteCond %{REQUEST_FILENAME} !-f
RewriteCond %{REQUEST_FILENAME} !-d
RewriteRule ^(.*)$ index.php?url=$1 [QSA,L]

# Compressão GZIP
<IfModule mod_deflate.c>
    AddOutputFilterByType DEFLATE text/html text/plain text/xml text/css text/javascript application/javascript
</IfModule>

# Cache headers
<IfModule mod_expires.c>
    ExpiresActive On
    ExpiresByType image/jpg "access plus 1 month"
    ExpiresByType image/jpeg "access plus 1 month"
    ExpiresByType image/gif "access plus 1 month"
    ExpiresByType image/png "access plus 1 month"
    ExpiresByType text/css "access plus 1 month"
    ExpiresByType application/pdf "access plus 1 month"
    ExpiresByType text/javascript "access plus 1 month"
    ExpiresByType text/html "access plus 600 seconds"
</IfModule>

# Proteção contra XSS e outros ataques
<IfModule mod_headers.c>
    Header set X-Content-Type-Options nosniff
    Header set X-Frame-Options DENY
    Header set X-XSS-Protection "1; mode=block"
</IfModule>
EOF

# Configuração do banco de dados
log "Configurando banco de dados MySQL..."

sudo mysql -e "CREATE DATABASE IF NOT EXISTS $DB_NAME;"
sudo mysql -e "CREATE USER IF NOT EXISTS '$DB_USER'@'localhost' IDENTIFIED BY '$DB_PASS';"
sudo mysql -e "GRANT ALL PRIVILEGES ON $DB_NAME.* TO '$DB_USER'@'localhost';"
sudo mysql -e "FLUSH PRIVILEGES;"

# Arquivo de configuração atualizado
log "Criando arquivo de configuração..."

cat > $PROJECT_DIR/config/database.php << EOF
<?php
// Configurações de Banco de Dados - Oobenn
define('DB_HOST', 'localhost');
define('DB_NAME', '$DB_NAME');
define('DB_USER', '$DB_USER');
define('DB_PASS', '$DB_PASS');
define('DB_CHARSET', 'utf8mb4');

// Conexão PDO
try {
    \$pdo = new PDO(
        "mysql:host=" . DB_HOST . ";dbname=" . DB_NAME . ";charset=" . DB_CHARSET,
        DB_USER, 
        DB_PASS,
        [
            PDO::ATTR_ERRMODE => PDO::ERRMODE_EXCEPTION,
            PDO::ATTR_DEFAULT_FETCH_MODE => PDO::FETCH_ASSOC,
            PDO::ATTR_EMULATE_PREPARES => false,
        ]
    );
} catch (PDOException \$e) {
    error_log("Erro de conexão: " . \$e->getMessage());
    die("Erro de conexão com o banco de dados.");
}
?>
EOF

# Configurações de aplicação atualizadas
cat > $PROJECT_DIR/config/app.php << 'EOF'
<?php
// Configurações da Aplicação Oobenn
define('APP_NAME', 'Oobenn - Instagram Clone');
define('APP_VERSION', '1.0.0');
define('APP_URL', 'http://localhost/oobenn'); // Altere para seu domínio

// Configurações de Upload
define('UPLOAD_DIR', 'uploads/');
define('MAX_FILE_SIZE', 10 * 1024 * 1024); // 10MB
define('ALLOWED_IMAGE_TYPES', ['jpg', 'jpeg', 'png', 'gif']);

// Configurações de Sessão
ini_set('session.cookie_httponly', 1);
ini_set('session.use_only_cookies', 1);
ini_set('session.cookie_secure', 0); // Mude para 1 se usar HTTPS

// Timezone
date_default_timezone_set('America/Sao_Paulo');

// Debug Mode (desative em produção)
define('DEBUG_MODE', true);
if (DEBUG_MODE) {
    error_reporting(E_ALL);
    ini_set('display_errors', 1);
} else {
    error_reporting(0);
    ini_set('display_errors', 0);
}
?>
EOF

# Permissões de diretórios
log "Configurando permissões..."
chmod 755 $PROJECT_DIR
chmod 777 $PROJECT_DIR/uploads
chmod 777 $PROJECT_DIR/assets/cache
chmod 644 $PROJECT_DIR/config/database.php
chmod 644 $PROJECT_DIR/config/app.php

# Instalar dependências Composer (se houver)
if [ -f "$PROJECT_DIR/composer.json" ]; then
    log "Instalando dependências Composer..."
    cd $PROJECT_DIR
    composer install --no-dev
fi

# Importar estrutura do banco (se existir SQL)
if [ -f "$PROJECT_DIR/database/schema.sql" ]; then
    log "Importando estrutura do banco de dados..."
    mysql -u $DB_USER -p$DB_PASS $DB_NAME < $PROJECT_DIR/database/schema.sql
fi

# Criar arquivo de instalação concluída
cat > $PROJECT_DIR/INSTALACAO_CONCLUIDA.md << EOF
# Instalação Oobenn Concluída!

## Configurações:
- **URL**: http://localhost/oobenn
- **Database**: $DB_NAME
- **Usuário DB**: $DB_USER
- **Senha DB**: $DB_PASS

## Próximos passos:
1. Configure seu virtual host no Apache/Nginx
2. Acesse http://seu-dominio/oobenn
3. Crie um usuário administrador
4. Configure o arquivo config/app.php para produção

## Segurança:
- Altere as senhas padrão
- Configure HTTPS
- Desative DEBUG_MODE em produção
- Faça backup regular do banco

EOF

log "Instalação concluída com sucesso!"
echo ""
echo "=========================================="
echo " CREDENCIAIS DO BANCO DE DADOS"
echo "=========================================="
echo "Database: $DB_NAME"
echo "Usuário: $DB_USER"
echo "Senha: $DB_PASS"
echo ""
echo "Arquivo de configuração: $PROJECT_DIR/INSTALACAO_CONCLUIDA.md"
echo "=========================================="

# Testar instalação
log "Testando instalação..."
php -l $PROJECT_DIR/index.php

if [ $? -eq 0 ]; then
    echo -e "${GREEN}✓ Instalação verificada com sucesso!${NC}"
else
    error "Erro na verificação da instalação"
fi