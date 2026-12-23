import axios from 'axios';
import { getApiUrl } from './config';

export const getStations = async () => {
  try {
    const response = await axios.get(getApiUrl('STATIONS'));
    return response.data;
  } catch (error) {
    console.error('Erreur récupération stations:', error.response?.data || error.message);
    throw error;
  }
};

export const createStation = async (stationData) => {
  try {
    console.log("=== DÉBUT createStation ===");
    console.log("Données reçues complètes:", JSON.stringify(stationData));
    console.log("Code reçu:", stationData.code);
    console.log("Type du code:", typeof stationData.code);
    console.log("Vérification si code existe:", 'code' in stationData);
    
    // Vérifier si le code est présent
    if (!stationData.code) {
      console.error("ERREUR: Le code est manquant dans stationData!");
    }
    
    // Conserver le format attendu par le backend
    const formattedData = {
      ...stationData,
      statut: stationData.statut || 'active',
    };
    
    console.log('Données formatées pour l\'envoi:', JSON.stringify(formattedData));
    console.log('Code dans formattedData:', formattedData.code);
    console.log("=== FIN createStation ===");
    
    const response = await axios.post(getApiUrl('STATIONS'), formattedData);
    return response.data;
  } catch (error) {
    console.error('Erreur détaillée création station:');
    console.error('Status:', error.response?.status);
    console.error('Data:', error.response?.data);
    console.error('Headers:', error.response?.headers);
    console.error('Message:', error.message);
    throw error;
  }
};

export const updateStation = async (id, stationData) => {
  try {
    // Conserver le format attendu par le backend
    const formattedData = {
      ...stationData,
      statut: stationData.statut || 'active',
    };
    
    // Supprimer uniquement _id qui pourrait causer des conflits
    delete formattedData._id;
    
    console.log('Données envoyées pour mise à jour:', formattedData);
    console.log('ID de la station:', id);
    
    const response = await axios.patch(`${getApiUrl('STATIONS')}/${id}`, formattedData);
    return response.data;
  } catch (error) {
    console.error('Erreur détaillée mise à jour station:');
    console.error('Status:', error.response?.status);
    console.error('Data:', error.response?.data);
    console.error('Headers:', error.response?.headers);
    console.error('Message:', error.message);
    throw error;
  }
};

export const deleteStation = async (id) => {
  try {
    const response = await axios.delete(`${getApiUrl('STATIONS')}/${id}`);
    return response.data;
  } catch (error) {
    console.error('Erreur suppression station:', error.response?.data || error.message);
    throw error;
  }
};