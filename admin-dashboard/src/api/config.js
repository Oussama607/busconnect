// src/api/config.js
const API_CONFIG = {
    BASE_URL: 'http://localhost:4000', // URL de base du backend
    ENDPOINTS: {
      BUS: '/api/bus',
      HORAIRES: '/api/horaires',
      NEARBY_STATIONS: '/api/stations/nearby', 
      LIGNES: '/api/lignes',
      STATIONS: '/api/stations',
      UTILISATEURS: '/api/utilisateurs',
      TICKETS: '/api/tickets',
      AUTH: '/api/auth',
      NOTIFICATIONS: '/api/notifications',
      RECOMMANDATIONS: '/api/recommandations'


    }
  };
  
  export const getApiUrl = (endpoint) => {
    if (!API_CONFIG.ENDPOINTS[endpoint]) {
      throw new Error(`Endpoint inconnu: ${endpoint}`);
    }
    return `${API_CONFIG.BASE_URL}${API_CONFIG.ENDPOINTS[endpoint]}`;
  };
  
  export default API_CONFIG;