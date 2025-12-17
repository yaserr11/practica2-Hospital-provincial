#!/bin/bash

##############################################################################
# Script de Gestión de Usuarios y Grupos - Hospital Provincial
# Práctica 3: Gestión de usuarios y grupos en GNU/Linux
# Autor: Sistema Informático Hospital Provincial
# Fecha: Diciembre 2025
##############################################################################

# Colores para output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # Sin color

# Archivos CSV
DEPT_CSV="departamentos.csv"
USER_CSV="usuarios.csv"

##############################################################################
# Función: Mostrar menú principal
##############################################################################
show_menu() {
    clear
    echo -e "${BLUE}=========================================="
    echo "  GESTIÓN USUARIOS - HOSPITAL PROVINCIAL"
    echo -e "==========================================${NC}"
    echo "1. Crear grupos desde CSV"
    echo "2. Crear usuarios desde CSV"
    echo "3. Eliminar usuarios desde CSV"
    echo "4. Eliminar grupos desde CSV"
    echo "5. Mostrar usuarios y grupos del sistema"
    echo "6. Salir"
    echo "=========================================="
    echo -n "Seleccione una opción [1-6]: "
}

##############################################################################
# Función: Crear grupos desde departamentos.csv
##############################################################################
create_groups() {
    echo -e "\n${BLUE}[INFO]${NC} Creando grupos desde ${DEPT_CSV}..."
    
    if [ ! -f "$DEPT_CSV" ]; then
        echo -e "${RED}[ERROR]${NC} No se encuentra el archivo $DEPT_CSV"
        return 1
    fi
    
    local line_count=0
    local created_count=0
    local exists_count=0
    
    # Leer CSV línea por línea (formato: grupo,descripcion)
    while IFS=',' read -r grupo descripcion; do
        line_count=$((line_count + 1))
        
        # Saltar la cabecera
        if [ $line_count -eq 1 ]; then
            continue
        fi
        
        # Eliminar espacios en blanco
        grupo=$(echo "$grupo" | xargs)
        descripcion=$(echo "$descripcion" | xargs)
        
        # Verificar si el grupo ya existe
        if getent group "$grupo" > /dev/null 2>&1; then
            echo -e "${YELLOW}[EXISTE]${NC} El grupo '$grupo' ya existe"
            exists_count=$((exists_count + 1))
        else
            # Crear el grupo
            if groupadd "$grupo" 2>/dev/null; then
                echo -e "${GREEN}[CREADO]${NC} Grupo '$grupo' - $descripcion"
                created_count=$((created_count + 1))
            else
                echo -e "${RED}[ERROR]${NC} No se pudo crear el grupo '$grupo'"
            fi
        fi
    done < "$DEPT_CSV"
    
    echo -e "\n${GREEN}Resumen:${NC} $created_count grupos creados, $exists_count ya existían"
}

##############################################################################
# Función: Crear usuarios desde usuarios.csv
##############################################################################
create_users() {
    echo -e "\n${BLUE}[INFO]${NC} Creando usuarios desde ${USER_CSV}..."
    
    if [ ! -f "$USER_CSV" ]; then
        echo -e "${RED}[ERROR]${NC} No se encuentra el archivo $USER_CSV"
        return 1
    fi
    
    local line_count=0
    local created_count=0
    local exists_count=0
    
    # Leer CSV línea por línea (formato: login,password,nombre,apellidos,descripcion,grupo)
    while IFS=',' read -r login password nombre apellidos descripcion grupo; do
        line_count=$((line_count + 1))
        
        # Saltar la cabecera
        if [ $line_count -eq 1 ]; then
            continue
        fi
        
        # Eliminar espacios en blanco
        login=$(echo "$login" | xargs)
        password=$(echo "$password" | xargs)
        nombre=$(echo "$nombre" | xargs)
        apellidos=$(echo "$apellidos" | xargs)
        descripcion=$(echo "$descripcion" | xargs)
        grupo=$(echo "$grupo" | xargs)
        
        # Verificar si el usuario ya existe
        if id "$login" &>/dev/null; then
            echo -e "${YELLOW}[EXISTE]${NC} El usuario '$login' ya existe"
            exists_count=$((exists_count + 1))
            continue
        fi
        
        # Verificar si el grupo existe
        if ! getent group "$grupo" > /dev/null 2>&1; then
            echo -e "${RED}[ERROR]${NC} El grupo '$grupo' no existe. Créelo primero."
            continue
        fi
        
        # Crear el usuario
        # -m: crear directorio home
        # -g: grupo principal
        # -c: comentario (GECOS)
        # -s: shell
        if useradd -m -g "$grupo" -c "$nombre $apellidos - $descripcion" -s /bin/bash "$login" 2>/dev/null; then
            # Establecer la contraseña
            echo "$login:$password" | chpasswd
            
            # Forzar cambio de contraseña en el próximo inicio de sesión
            chage -d 0 "$login"
            
            echo -e "${GREEN}[CREADO]${NC} Usuario '$login' ($nombre $apellidos) en grupo '$grupo'"
            created_count=$((created_count + 1))
        else
            echo -e "${RED}[ERROR]${NC} No se pudo crear el usuario '$login'"
        fi
    done < "$USER_CSV"
    
    echo -e "\n${GREEN}Resumen:${NC} $created_count usuarios creados, $exists_count ya existían"
    echo -e "${BLUE}[INFO]${NC} Los usuarios deberán cambiar su contraseña en el primer inicio de sesión"
}

##############################################################################
# Función: Eliminar usuarios desde CSV
##############################################################################
delete_users() {
    echo -e "\n${BLUE}[INFO]${NC} Eliminando usuarios desde ${USER_CSV}..."
    
    if [ ! -f "$USER_CSV" ]; then
        echo -e "${RED}[ERROR]${NC} No se encuentra el archivo $USER_CSV"
        return 1
    fi
    
    echo -e "${YELLOW}[ADVERTENCIA]${NC} Esta acción eliminará los usuarios y sus directorios home"
    read -p "¿Está seguro? (s/n): " confirm
    
    if [ "$confirm" != "s" ] && [ "$confirm" != "S" ]; then
        echo -e "${BLUE}[INFO]${NC} Operación cancelada"
        return 0
    fi
    
    local line_count=0
    local deleted_count=0
    local notfound_count=0
    
    # Leer CSV línea por línea
    while IFS=',' read -r login password nombre apellidos descripcion grupo; do
        line_count=$((line_count + 1))
        
        # Saltar la cabecera
        if [ $line_count -eq 1 ]; then
            continue
        fi
        
        login=$(echo "$login" | xargs)
        
        # Verificar si el usuario existe
        if id "$login" &>/dev/null; then
            # Eliminar usuario y su directorio home (-r)
            if userdel -r "$login" 2>/dev/null; then
                echo -e "${GREEN}[ELIMINADO]${NC} Usuario '$login' eliminado"
                deleted_count=$((deleted_count + 1))
            else
                echo -e "${RED}[ERROR]${NC} No se pudo eliminar el usuario '$login'"
            fi
        else
            echo -e "${YELLOW}[NO EXISTE]${NC} El usuario '$login' no existe"
            notfound_count=$((notfound_count + 1))
        fi
    done < "$USER_CSV"
    
    echo -e "\n${GREEN}Resumen:${NC} $deleted_count usuarios eliminados, $notfound_count no encontrados"
}

##############################################################################
# Función: Eliminar grupos desde CSV
##############################################################################
delete_groups() {
    echo -e "\n${BLUE}[INFO]${NC} Eliminando grupos desde ${DEPT_CSV}..."
    
    if [ ! -f "$DEPT_CSV" ]; then
        echo -e "${RED}[ERROR]${NC} No se encuentra el archivo $DEPT_CSV"
        return 1
    fi
    
    echo -e "${YELLOW}[ADVERTENCIA]${NC} Asegúrese de eliminar todos los usuarios de estos grupos primero"
    read -p "¿Está seguro? (s/n): " confirm
    
    if [ "$confirm" != "s" ] && [ "$confirm" != "S" ]; then
        echo -e "${BLUE}[INFO]${NC} Operación cancelada"
        return 0
    fi
    
    local line_count=0
    local deleted_count=0
    local notfound_count=0
    
    # Leer CSV línea por línea
    while IFS=',' read -r grupo descripcion; do
        line_count=$((line_count + 1))
        
        # Saltar la cabecera
        if [ $line_count -eq 1 ]; then
            continue
        fi
        
        grupo=$(echo "$grupo" | xargs)
        
        # Verificar si el grupo existe
        if getent group "$grupo" > /dev/null 2>&1; then
            # Verificar si hay usuarios en el grupo
            local users_in_group=$(getent group "$grupo" | cut -d: -f4)
            if [ -n "$users_in_group" ]; then
                echo -e "${YELLOW}[ADVERTENCIA]${NC} El grupo '$grupo' tiene usuarios: $users_in_group"
                echo -e "${YELLOW}[OMITIDO]${NC} Elimine los usuarios primero"
                continue
            fi
            
            # Eliminar el grupo
            if groupdel "$grupo" 2>/dev/null; then
                echo -e "${GREEN}[ELIMINADO]${NC} Grupo '$grupo' eliminado"
                deleted_count=$((deleted_count + 1))
            else
                echo -e "${RED}[ERROR]${NC} No se pudo eliminar el grupo '$grupo'"
            fi
        else
            echo -e "${YELLOW}[NO EXISTE]${NC} El grupo '$grupo' no existe"
            notfound_count=$((notfound_count + 1))
        fi
    done < "$DEPT_CSV"
    
    echo -e "\n${GREEN}Resumen:${NC} $deleted_count grupos eliminados, $notfound_count no encontrados"
}

##############################################################################
# Función: Mostrar usuarios y grupos
##############################################################################
show_users_groups() {
    echo -e "\n${BLUE}=========================================="
    echo "  GRUPOS DEL SISTEMA"
    echo -e "==========================================${NC}"
    
    if [ -f "$DEPT_CSV" ]; then
        local line_count=0
        while IFS=',' read -r grupo descripcion; do
            line_count=$((line_count + 1))
            if [ $line_count -eq 1 ]; then
                continue
            fi
            
            grupo=$(echo "$grupo" | xargs)
            
            if getent group "$grupo" > /dev/null 2>&1; then
                local gid=$(getent group "$grupo" | cut -d: -f3)
                local members=$(getent group "$grupo" | cut -d: -f4)
                echo -e "${GREEN}Grupo:${NC} $grupo (GID: $gid)"
                echo -e "  Descripción: $descripcion"
                if [ -n "$members" ]; then
                    echo -e "  Miembros: $members"
                else
                    echo -e "  Miembros: (ninguno)"
                fi
                echo ""
            fi
        done < "$DEPT_CSV"
    fi
    
    echo -e "${BLUE}=========================================="
    echo "  USUARIOS DEL SISTEMA"
    echo -e "==========================================${NC}"
    
    if [ -f "$USER_CSV" ]; then
        local line_count=0
        while IFS=',' read -r login password nombre apellidos descripcion grupo; do
            line_count=$((line_count + 1))
            if [ $line_count -eq 1 ]; then
                continue
            fi
            
            login=$(echo "$login" | xargs)
            
            if id "$login" &>/dev/null; then
                local uid=$(id -u "$login")
                local gid=$(id -g "$login")
                local groups=$(id -Gn "$login" | tr ' ' ',')
                local home=$(getent passwd "$login" | cut -d: -f6)
                local shell=$(getent passwd "$login" | cut -d: -f7)
                
                echo -e "${GREEN}Usuario:${NC} $login (UID: $uid)"
                echo -e "  Nombre: $nombre $apellidos"
                echo -e "  Descripción: $descripcion"
                echo -e "  Grupo principal: $grupo (GID: $gid)"
                echo -e "  Grupos: $groups"
                echo -e "  Home: $home"
                echo -e "  Shell: $shell"
                
                # Información de contraseña
                local pass_info=$(chage -l "$login" 2>/dev/null | grep "Last password change")
                if [ -n "$pass_info" ]; then
                    echo -e "  ${pass_info}"
                fi
                echo ""
            fi
        done < "$USER_CSV"
    fi
}

##############################################################################
# MAIN - Menú principal
##############################################################################
main() {
    # Verificar si se ejecuta como root
    if [ "$EUID" -ne 0 ]; then 
        echo -e "${RED}[ERROR]${NC} Este script debe ejecutarse como root"
        echo "Ejecute: sudo $0"
        exit 1
    fi
    
    while true; do
        show_menu
        read option
        
        case $option in
            1)
                create_groups
                read -p "Presione Enter para continuar..."
                ;;
            2)
                create_users
                read -p "Presione Enter para continuar..."
                ;;
            3)
                delete_users
                read -p "Presione Enter para continuar..."
                ;;
            4)
                delete_groups
                read -p "Presione Enter para continuar..."
                ;;
            5)
                show_users_groups
                read -p "Presione Enter para continuar..."
                ;;
            6)
                echo -e "\n${GREEN}¡Hasta luego!${NC}"
                exit 0
                ;;
            *)
                echo -e "${RED}[ERROR]${NC} Opción inválida"
                read -p "Presione Enter para continuar..."
                ;;
        esac
    done
}

# Ejecutar el menú principal
main