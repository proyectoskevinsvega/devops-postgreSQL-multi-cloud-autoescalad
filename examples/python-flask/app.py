from flask import Flask, request, jsonify
import psycopg2
from psycopg2 import pool
import os
import logging
from datetime import datetime
import json

# Configurar logging
logging.basicConfig(level=logging.INFO)
logger = logging.getLogger(__name__)

app = Flask(__name__)

# Configuración de PostgreSQL
POSTGRES_CONFIG = {
    'host': os.getenv('POSTGRES_HOST', 'postgresql.postgresql.svc.cluster.local'),
    'port': os.getenv('POSTGRES_PORT', '5432'),
    'database': os.getenv('POSTGRES_DB', 'appdb'),
    'user': os.getenv('POSTGRES_USER', 'postgres'),
    'password': os.getenv('POSTGRES_PASSWORD', 'postgrespassword')
}

# Pool de conexiones
connection_pool = None

def get_connection_pool():
    """Obtener pool de conexiones"""
    global connection_pool
    if connection_pool is None:
        try:
            connection_pool = psycopg2.pool.ThreadedConnectionPool(
                minconn=1,
                maxconn=20,
                **POSTGRES_CONFIG
            )
            logger.info("Pool de conexiones creado exitosamente")
        except Exception as e:
            logger.error(f"Error creando pool de conexiones: {e}")
            raise
    return connection_pool

def get_connection():
    """Obtener conexión del pool"""
    try:
        pool = get_connection_pool()
        return pool.getconn()
    except Exception as e:
        logger.error(f"Error obteniendo conexión: {e}")
        raise

def return_connection(conn):
    """Devolver conexión al pool"""
    try:
        pool = get_connection_pool()
        pool.putconn(conn)
    except Exception as e:
        logger.error(f"Error devolviendo conexión: {e}")

def test_connection():
    """Probar conexión a PostgreSQL"""
    try:
        conn = get_connection()
        cursor = conn.cursor()
        cursor.execute('SELECT NOW()')
        result = cursor.fetchone()
        cursor.close()
        return_connection(conn)
        return {'connected': True, 'timestamp': str(result[0])}
    except Exception as e:
        logger.error(f"Error probando conexión: {e}")
        return {'connected': False, 'error': str(e)}

@app.route('/')
def home():
    """Endpoint principal"""
    return jsonify({
        'message': 'PostgreSQL Python Flask Example API',
        'version': '1.0.0',
        'status': 'running',
        'timestamp': datetime.now().isoformat()
    })

@app.route('/health')
def health():
    """Health check endpoint"""
    connection = test_connection()
    return jsonify({
        'status': 'healthy' if connection['connected'] else 'unhealthy',
        'database': 'connected' if connection['connected'] else 'disconnected',
        'timestamp': datetime.now().isoformat(),
        **connection
    })

@app.route('/api/users', methods=['GET'])
def get_users():
    """Obtener todos los usuarios"""
    try:
        conn = get_connection()
        cursor = conn.cursor()
        cursor.execute('SELECT * FROM app_schema.users ORDER BY created_at DESC')
        rows = cursor.fetchall()
        
        users = []
        for row in rows:
            users.append({
                'id': row[0],
                'username': row[1],
                'email': row[2],
                'created_at': row[3].isoformat() if row[3] else None,
                'updated_at': row[4].isoformat() if row[4] else None
            })
        
        cursor.close()
        return_connection(conn)
        
        return jsonify({
            'success': True,
            'data': users,
            'count': len(users)
        })
    except Exception as e:
        logger.error(f"Error obteniendo usuarios: {e}")
        return jsonify({
            'success': False,
            'error': str(e)
        }), 500

@app.route('/api/users', methods=['POST'])
def create_user():
    """Crear nuevo usuario"""
    try:
        data = request.get_json()
        username = data.get('username')
        email = data.get('email')
        
        if not username or not email:
            return jsonify({
                'success': False,
                'error': 'Username y email son requeridos'
            }), 400
        
        conn = get_connection()
        cursor = conn.cursor()
        cursor.execute(
            'INSERT INTO app_schema.users (username, email) VALUES (%s, %s) RETURNING *',
            (username, email)
        )
        row = cursor.fetchone()
        conn.commit()
        cursor.close()
        return_connection(conn)
        
        return jsonify({
            'success': True,
            'data': {
                'id': row[0],
                'username': row[1],
                'email': row[2],
                'created_at': row[3].isoformat() if row[3] else None,
                'updated_at': row[4].isoformat() if row[4] else None
            }
        }), 201
    except Exception as e:
        logger.error(f"Error creando usuario: {e}")
        return jsonify({
            'success': False,
            'error': str(e)
        }), 500

@app.route('/api/users/<int:user_id>', methods=['GET'])
def get_user(user_id):
    """Obtener usuario por ID"""
    try:
        conn = get_connection()
        cursor = conn.cursor()
        cursor.execute('SELECT * FROM app_schema.users WHERE id = %s', (user_id,))
        row = cursor.fetchone()
        cursor.close()
        return_connection(conn)
        
        if not row:
            return jsonify({
                'success': False,
                'error': 'Usuario no encontrado'
            }), 404
        
        return jsonify({
            'success': True,
            'data': {
                'id': row[0],
                'username': row[1],
                'email': row[2],
                'created_at': row[3].isoformat() if row[3] else None,
                'updated_at': row[4].isoformat() if row[4] else None
            }
        })
    except Exception as e:
        logger.error(f"Error obteniendo usuario: {e}")
        return jsonify({
            'success': False,
            'error': str(e)
        }), 500

@app.route('/api/users/<int:user_id>', methods=['PUT'])
def update_user(user_id):
    """Actualizar usuario"""
    try:
        data = request.get_json()
        username = data.get('username')
        email = data.get('email')
        
        conn = get_connection()
        cursor = conn.cursor()
        cursor.execute(
            'UPDATE app_schema.users SET username = %s, email = %s, updated_at = CURRENT_TIMESTAMP WHERE id = %s RETURNING *',
            (username, email, user_id)
        )
        row = cursor.fetchone()
        conn.commit()
        cursor.close()
        return_connection(conn)
        
        if not row:
            return jsonify({
                'success': False,
                'error': 'Usuario no encontrado'
            }), 404
        
        return jsonify({
            'success': True,
            'data': {
                'id': row[0],
                'username': row[1],
                'email': row[2],
                'created_at': row[3].isoformat() if row[3] else None,
                'updated_at': row[4].isoformat() if row[4] else None
            }
        })
    except Exception as e:
        logger.error(f"Error actualizando usuario: {e}")
        return jsonify({
            'success': False,
            'error': str(e)
        }), 500

@app.route('/api/users/<int:user_id>', methods=['DELETE'])
def delete_user(user_id):
    """Eliminar usuario"""
    try:
        conn = get_connection()
        cursor = conn.cursor()
        cursor.execute('DELETE FROM app_schema.users WHERE id = %s RETURNING *', (user_id,))
        row = cursor.fetchone()
        conn.commit()
        cursor.close()
        return_connection(conn)
        
        if not row:
            return jsonify({
                'success': False,
                'error': 'Usuario no encontrado'
            }), 404
        
        return jsonify({
            'success': True,
            'message': 'Usuario eliminado exitosamente',
            'data': {
                'id': row[0],
                'username': row[1],
                'email': row[2],
                'created_at': row[3].isoformat() if row[3] else None,
                'updated_at': row[4].isoformat() if row[4] else None
            }
        })
    except Exception as e:
        logger.error(f"Error eliminando usuario: {e}")
        return jsonify({
            'success': False,
            'error': str(e)
        }), 500

@app.route('/api/test', methods=['GET'])
def test_postgresql():
    """Probar conexión a PostgreSQL"""
    try:
        conn = get_connection()
        cursor = conn.cursor()
        
        # Crear tabla de prueba si no existe
        cursor.execute('''
            CREATE TABLE IF NOT EXISTS test_table (
                id SERIAL PRIMARY KEY,
                message TEXT,
                created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
            )
        ''')
        
        # Insertar datos de prueba
        cursor.execute(
            'INSERT INTO test_table (message) VALUES (%s)',
            (f'Mensaje desde Python - {datetime.now().isoformat()}',)
        )
        
        # Consultar datos
        cursor.execute('SELECT * FROM test_table ORDER BY created_at DESC LIMIT 5')
        rows = cursor.fetchall()
        
        conn.commit()
        cursor.close()
        return_connection(conn)
        
        data = []
        for row in rows:
            data.append({
                'id': row[0],
                'message': row[1],
                'created_at': row[2].isoformat() if row[2] else None
            })
        
        return jsonify({
            'success': True,
            'message': 'Conexión a PostgreSQL exitosa',
            'data': data
        })
    except Exception as e:
        logger.error(f"Error probando PostgreSQL: {e}")
        return jsonify({
            'success': False,
            'error': str(e)
        }), 500

@app.errorhandler(404)
def not_found(error):
    """Manejo de errores 404"""
    return jsonify({
        'success': False,
        'error': 'Ruta no encontrada'
    }), 404

@app.errorhandler(500)
def internal_error(error):
    """Manejo de errores 500"""
    return jsonify({
        'success': False,
        'error': 'Error interno del servidor'
    }), 500

if __name__ == '__main__':
    port = int(os.getenv('PORT', 5000))
    debug = os.getenv('FLASK_DEBUG', 'False').lower() == 'true'
    
    logger.info(f"Iniciando servidor Flask en puerto {port}")
    logger.info(f"Conectando a PostgreSQL en: {POSTGRES_CONFIG['host']}:{POSTGRES_CONFIG['port']}")
    
    app.run(host='0.0.0.0', port=port, debug=debug)
