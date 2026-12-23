import axios from 'axios';
import { getApiUrl } from './config';

// Configuration de base pour axios
const api = axios.create({
  baseURL: 'http://localhost:4000',
  headers: {
    'Content-Type': 'application/json',
  },
});

// Ajouter automatiquement le token à toutes les requêtes
api.interceptors.request.use(
  (config) => {
    const token = localStorage.getItem('userToken');
    if (token) {
      config.headers.Authorization = `Bearer ${token}`;
    }
    return config;
  },
  (error) => {
    return Promise.reject(error);
  }
);

const authApi = axios.create({
  baseURL: 'http://localhost:4000/api/auth',
  headers: {
    'Content-Type': 'application/json',
  },
});

export const getUtilisateurs = async () => {
  try {
    console.log('Récupération des utilisateurs...');
    
    // Appel direct sans token
    const response = await axios.get(getApiUrl('UTILISATEURS'));
    console.log('Réponse API:', response);
    
    return response.data.utilisateurs || response.data;
  } catch (error) {
    console.error('Erreur lors de la récupération des utilisateurs:', error.response || error);
    throw error;
  }
};

export const createUtilisateur = async (utilisateurData) => {
  try {
    const response = await authApi.post('/register', {
      ...utilisateurData,
      statut: 'en attente'
    });
    return response.data;
  } catch (error) {
    console.error('Erreur création utilisateur:', error.response?.data || error.message);
    throw error;
  }
};

export const updateUtilisateur = async (id, utilisateurData) => {
  try {
    const response = await api.put(`${getApiUrl('UTILISATEURS')}/${id}`, utilisateurData);
    return { success: true, data: response.data };
  } catch (error) {
    const errorMessage = error.response?.data?.message || 
                        error.response?.data?.errors?.[0]?.msg || 
                        error.message;
    console.error('Erreur mise à jour utilisateur:', errorMessage);
    return { success: false, message: errorMessage };
  }
};

export const deleteUtilisateur = async (id) => {
  try {
    const response = await api.delete(`${getApiUrl('UTILISATEURS')}/${id}`);
    return response.data;
  } catch (error) {
    console.error('Erreur suppression utilisateur:', error.response?.data || error.message);
    throw error;
  }
};

export const verifyEmail = async (email, code) => {
  try {
    const response = await authApi.post('/verify-email', { email, code });
    return response.data;
  } catch (error) {
    console.error('Erreur vérification email:', error.response?.data || error.message);
    throw error;
  }
};

export const resendVerificationCode = async (email) => {
  try {
    const response = await authApi.post('/resend-verification', { email });
    return response.data;
  } catch (error) {
    console.error('Erreur renvoi code vérification:', error.response?.data || error.message);
    throw error;
  }
};