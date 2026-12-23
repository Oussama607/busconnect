import axios from 'axios';
import { getApiUrl } from './config';

export const getLignes = async () => {
  try {
    const response = await axios.get(getApiUrl('LIGNES'));
    console.log('Réponse API:', response); // Pour le débogage
    return response.data;
  } catch (error) {
    console.error('Erreur API:', error.response || error);
    throw error;
  }
};

export const createLigne = async (ligneData) => {
  try {
    const response = await axios.post(getApiUrl('LIGNES'), {
      ...ligneData,
      statut: ligneData.statut || 'active',
      numero: ligneData.numero || '' // Gérer le cas où le numéro est vide
    });
    return response.data;
  } catch (error) {
    console.error('Erreur création ligne:', error.response?.data || error.message);
    throw error;
  }
};

export const updateLigne = async (id, ligneData) => {
  try {
    const response = await axios.put(`${getApiUrl('LIGNES')}/${id}`, {
      ...ligneData,
      numero: ligneData.numero || ''
    });
    return response.data;
  } catch (error) {
    console.error('Erreur mise à jour ligne:', error.response?.data || error.message);
    throw error;
  }
};

export const deleteLigne = async (id) => {
  try {
    const response = await axios.delete(`${getApiUrl('LIGNES')}/${id}`);
    return response.data;
  } catch (error) {
    console.error('Erreur suppression ligne:', error.response?.data || error.message);
    throw error;
  }
};