import axios from 'axios';
import { getApiUrl } from './config';

// Obtenir tous les horaires
export const getHoraires = async (filters = {}) => {
  try {
    // Construire les paramètres de requête à partir des filtres
    const params = {};
    if (filters.jour) params.jour = filters.jour;
    if (filters.bus_id) params.bus_id = filters.bus_id;
    
    const response = await axios.get(getApiUrl('HORAIRES'), { params });
    return response.data;
  } catch (error) {
    console.error('Erreur lors de la récupération des horaires:', error);
    throw error;
  }
};

// Obtenir un horaire par ID
export const getHoraireById = async (id) => {
  try {
    const response = await axios.get(`${getApiUrl('HORAIRES')}/${id}`);
    return response.data;
  } catch (error) {
    console.error(`Erreur lors de la récupération de l'horaire ${id}:`, error);
    throw error;
  }
};

// Créer un nouvel horaire
export const createHoraire = async (horaireData) => {
  try {
    // Adapter le format jour -> jours pour compatibilité
    let formattedData = { ...horaireData };
    
    // Si jour est fourni mais pas jours, convertir en tableau
    if (formattedData.jour && !formattedData.jours) {
      formattedData.jours = [formattedData.jour];
      delete formattedData.jour;
    }
    
    // S'assurer que les heures sont au bon format (HH:MM)
    if (formattedData.heure_depart) {
      const match = formattedData.heure_depart.match(/^(\d{1,2}):(\d{2})$/);
      if (match) {
        const [_, hours, minutes] = match;
        formattedData.heure_depart = `${hours.padStart(2, '0')}:${minutes}`;
      }
    }
    
    if (formattedData.heure_arrivee) {
      const match = formattedData.heure_arrivee.match(/^(\d{1,2}):(\d{2})$/);
      if (match) {
        const [_, hours, minutes] = match;
        formattedData.heure_arrivee = `${hours.padStart(2, '0')}:${minutes}`;
      }
    }
    
    // Faire correspondre bus_id à bus pour compatibilité
    if (formattedData.bus_id && !formattedData.bus) {
      formattedData.bus = formattedData.bus_id;
    } else if (formattedData.bus && !formattedData.bus_id) {
      formattedData.bus_id = formattedData.bus;
    }
    
    const response = await axios.post(getApiUrl('HORAIRES'), formattedData);
    return response.data;
  } catch (error) {
    console.error('Erreur lors de la création de l\'horaire:', error);
    throw error;
  }
};

// Mettre à jour un horaire
export const updateHoraire = async (id, horaireData) => {
  try {
    // Mêmes adaptations que pour la création
    let formattedData = { ...horaireData };
    
    if (formattedData.jour && !formattedData.jours) {
      formattedData.jours = [formattedData.jour];
      delete formattedData.jour;
    }
    
    if (formattedData.heure_depart) {
      const match = formattedData.heure_depart.match(/^(\d{1,2}):(\d{2})$/);
      if (match) {
        const [_, hours, minutes] = match;
        formattedData.heure_depart = `${hours.padStart(2, '0')}:${minutes}`;
      }
    }
    
    if (formattedData.heure_arrivee) {
      const match = formattedData.heure_arrivee.match(/^(\d{1,2}):(\d{2})$/);
      if (match) {
        const [_, hours, minutes] = match;
        formattedData.heure_arrivee = `${hours.padStart(2, '0')}:${minutes}`;
      }
    }
    
    if (formattedData.bus_id && !formattedData.bus) {
      formattedData.bus = formattedData.bus_id;
    } else if (formattedData.bus && !formattedData.bus_id) {
      formattedData.bus_id = formattedData.bus;
    }
    
    const response = await axios.put(`${getApiUrl('HORAIRES')}/${id}`, formattedData);
    return response.data;
  } catch (error) {
    console.error(`Erreur lors de la mise à jour de l'horaire ${id}:`, error);
    throw error;
  }
};

// Supprimer un horaire
export const deleteHoraire = async (id) => {
  try {
    const response = await axios.delete(`${getApiUrl('HORAIRES')}/${id}`);
    return response.data;
  } catch (error) {
    console.error(`Erreur lors de la suppression de l'horaire ${id}:`, error);
    throw error;
  }
};

// Obtenir les horaires pour une station spécifique
export const getHorairesParStation = async (stationId, jour = '') => {
  try {
    const params = {};
    if (jour) params.jour = jour;
    
    const response = await axios.get(`${getApiUrl('HORAIRES')}/station/${stationId}`, { params });
    return response.data;
  } catch (error) {
    console.error(`Erreur lors de la récupération des horaires pour la station ${stationId}:`, error);
    throw error;
  }
};

// Obtenir les horaires pour un bus spécifique
export const getHorairesParBus = async (busId, jour = '') => {
  try {
    const params = {};
    if (jour) params.jour = jour;
    
    const response = await axios.get(`${getApiUrl('BUS')}/${busId}/horaires`, { params });
    return response.data;
  } catch (error) {
    console.error(`Erreur lors de la récupération des horaires pour le bus ${busId}:`, error);
    throw error;
  }
};