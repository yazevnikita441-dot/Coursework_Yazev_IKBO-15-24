/**
 * Configuration utilities for reading environment variables and Docker secrets
 */
const fs = require('fs');
const path = require('path');

/**
 * Read secret from environment variable or Docker secret file
 * @param {string} envVar - Environment variable name
 * @param {string|null} fileVar - Optional file path (usually /run/secrets/<secret_name>)
 * @returns {string} Secret value
 */
function readSecret(envVar, fileVar = null) {
    // First try to read from file if fileVar is provided
    if (fileVar && fs.existsSync(fileVar)) {
        try {
            return fs.readFileSync(fileVar, 'utf8').trim();
        } catch (error) {
            console.warn(`Failed to read secret from ${fileVar}:`, error.message);
        }
    }
    
    // Fallback to environment variable
    return process.env[envVar] || '';
}

/**
 * Get Redis URL from environment or secrets
 * @returns {string} Redis URL
 */
function getRedisUrl() {
    const redisPassword = readSecret('REDIS_PASSWORD', process.env.REDIS_PASSWORD_FILE);
    if (redisPassword) {
        const redisHost = process.env.REDIS_HOST || 'redis';
        const redisPort = process.env.REDIS_PORT || '6379';
        return `redis://:${redisPassword}@${redisHost}:${redisPort}/0`;
    }
    return process.env.REDIS_URL || 'redis://redis:6379/0';
}

module.exports = {
    readSecret,
    getRedisUrl
};

