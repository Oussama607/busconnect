import axios from 'axios';
import { getApiUrl } from './config';

export const getTickets = async () => {
  try {
    console.log('🔍 Récupération des tickets avec populate...');
    
    const response = await axios.get(getApiUrl('TICKETS'), {
      params: { 
        populate: 'utilisateur,horaire' 
      }
    });
    
    console.log('📊 Réponse brute de l\'API:', response.data);
    console.log('🔢 Nombre de tickets reçus:', response.data.length);
    
    // Vérifier le premier ticket pour debug
    if (response.data.length > 0) {
      console.log('🎫 Premier ticket (exemple):', response.data[0]);
      console.log('👤 Utilisateur du premier ticket:', response.data[0].utilisateur);
      console.log('⏰ Horaire du premier ticket:', response.data[0].horaire);
    }
    
    return response.data;
  } catch (error) {
    console.error('❌ Erreur récupération tickets:', error.response?.data || error.message);
    throw error;
  }
};

export const createTicket = async (ticketData) => {
  try {
    const response = await axios.post(getApiUrl('TICKETS'), {
      ...ticketData,
      date_achat: ticketData.date_achat || new Date(),
      est_valide: ticketData.est_valide !== false
    });
    return response.data;
  } catch (error) {
    console.error('Erreur création ticket:', error.response?.data || error.message);
    throw error;
  }
};

export const updateTicket = async (id, ticketData) => {
  try {
    const response = await axios.put(`${getApiUrl('TICKETS')}/${id}`, ticketData);
    return response.data;
  } catch (error) {
    console.error('Erreur mise à jour ticket:', error.response?.data || error.message);
    throw error;
  }
};

export const deleteTicket = async (id) => {
  try {
    const response = await axios.delete(`${getApiUrl('TICKETS')}/${id}`);
    return response.data;
  } catch (error) {
    console.error('Erreur suppression ticket:', error.response?.data || error.message);
    throw error;
  }
};