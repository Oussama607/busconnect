// api/recommandations.js
import axios from 'axios';
import { getApiUrl } from './config';

// Récupérer toutes les recommandations depuis l'API admin (sans authentification)
export const getRecommandations = async () => {
  try {
    const response = await axios.get(`${getApiUrl('RECOMMANDATIONS')}/admin-dashboard`);
    return response.data;
  } catch (error) {
    console.error('Erreur lors de la récupération des recommandations:', error);
    throw error;
  }
};

// Marquer une recommandation comme lue
export const markAsRead = async (id) => {
  try {
    const response = await axios.patch(`${getApiUrl('RECOMMANDATIONS')}/${id}/lu`, { lu: true });
    return response.data;
  } catch (error) {
    console.error('Erreur lors du marquage de la recommandation comme lue:', error);
    throw error;
  }
};

// Répondre à une recommandation
export const replyToRecommandation = async (id, message) => {
  try {
    const response = await axios.post(`${getApiUrl('RECOMMANDATIONS')}/${id}/repondre`, { message });
    return response.data;
  } catch (error) {
    console.error('Erreur lors de l\'envoi de la réponse:', error);
    throw error;
  }
};

// Supprimer une recommandation
export const deleteRecommandation = async (id) => {
  try {
    const response = await axios.delete(`${getApiUrl('RECOMMANDATIONS')}/${id}`);
    return response.data;
  } catch (error) {
    console.error('Erreur lors de la suppression de la recommandation:', error);
    throw error;
  }
};

// Créer une nouvelle recommandation
export const createRecommandation = async (recommandationData) => {
  try {
    const response = await axios.post(getApiUrl('RECOMMANDATIONS'), recommandationData);
    return response.data;
  } catch (error) {
    console.error('Erreur lors de la création de la recommandation:', error);
    throw error;
  }
};