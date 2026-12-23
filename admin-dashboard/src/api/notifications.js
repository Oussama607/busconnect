import axios from 'axios';
import { getApiUrl } from './config';

const api = axios.create({
  headers: {
    'Content-Type': 'application/json',
  },
});

export const getNotifications = async () => {
  try {
    const response = await api.get(getApiUrl('NOTIFICATIONS'));
    return response.data;
  } catch (error) {
    console.error('Erreur lors de la récupération des notifications:', error);
    throw error;
  }
};

export const createNotification = async (notificationData) => {
  try {
    const response = await api.post(getApiUrl('NOTIFICATIONS'), notificationData);
    return response.data;
  } catch (error) {
    console.error('Erreur création notification:', error.response?.data || error.message);
    throw error;
  }
};

export const updateNotification = async (id, notificationData) => {
  try {
    const response = await api.put(`${getApiUrl('NOTIFICATIONS')}/${id}`, notificationData);
    return response.data;
  } catch (error) {
    console.error('Erreur mise à jour notification:', error);
    throw error;
  }
};

export const deleteNotification = async (id) => {
  try {
    const response = await api.delete(`${getApiUrl('NOTIFICATIONS')}/${id}`);
    return response.data;
  } catch (error) {
    console.error('Erreur suppression notification:', error);
    throw error;
  }
};

export const getNotificationDestinataire = async (id) => {
  try {
    const response = await api.get(`${getApiUrl('NOTIFICATIONS')}/${id}/destinataire`);
    return response.data;
  } catch (error) {
    console.error('Erreur récupération destinataire:', error);
    throw error;
  }
};