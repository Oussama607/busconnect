import React from 'react';
import { FaExclamationTriangle, FaInfoCircle, FaTimes } from 'react-icons/fa';

const BusErrorHandler = ({ error, onClose }) => {
  // Analyser l'erreur pour fournir des conseils spécifiques
  const getErrorDetails = () => {
    if (!error) return null;
    
    const errorMessage = error.message || error.toString();
    
    // Erreurs liées au matricule
    if (errorMessage.includes('matricule')) {
      return {
        title: 'Erreur de matricule',
        message: errorMessage,
        tips: [
          'Le matricule doit contenir 2 lettres majuscules suivies de 3 ou 4 chiffres (ex: AB123)',
          'Vérifiez que le matricule n\'est pas déjà utilisé par un autre bus',
          'Les lettres doivent être en majuscules'
        ]
      };
    }
    
    // Erreurs liées à la capacité
    if (errorMessage.includes('capacité')) {
      return {
        title: 'Erreur de capacité',
        message: errorMessage,
        tips: [
          'La capacité doit être un nombre entier positif',
          'Vérifiez que la valeur entrée est un nombre valide'
        ]
      };
    }
    
    // Erreurs liées au numéro
    if (errorMessage.includes('numéro')) {
      return {
        title: 'Erreur de numéro',
        message: errorMessage,
        tips: [
          'Le numéro du bus est obligatoire',
          'Vérifiez que le numéro n\'est pas déjà utilisé par un autre bus'
        ]
      };
    }
    
    // Erreurs de connexion
    if (errorMessage.includes('connexion') || errorMessage.includes('serveur')) {
      return {
        title: 'Erreur de connexion',
        message: errorMessage,
        tips: [
          'Vérifiez votre connexion internet',
          'Le serveur peut être temporairement indisponible',
          'Réessayez dans quelques instants'
        ]
      };
    }
    
    // Erreur par défaut
    return {
      title: 'Erreur lors de la création du bus',
      message: errorMessage,
      tips: [
        'Vérifiez que tous les champs obligatoires sont remplis correctement',
        'Assurez-vous que les données respectent les formats requis'
      ]
    };
  };
  
  const errorDetails = getErrorDetails();
  
  if (!errorDetails) return null;
  
  return (
    <div className="error-container">
      <div className="error-header">
        <FaExclamationTriangle className="error-icon" />
        <h3>{errorDetails.title}</h3>
        <button className="close-button" onClick={onClose}>
          <FaTimes />
        </button>
      </div>
      
      <div className="error-body">
        <p className="error-message">{errorDetails.message}</p>
        
        {errorDetails.tips && errorDetails.tips.length > 0 && (
          <div className="error-tips">
            <div className="tips-header">
              <FaInfoCircle className="info-icon" />
              <span>Suggestions pour résoudre le problème :</span>
            </div>
            <ul>
              {errorDetails.tips.map((tip, index) => (
                <li key={index}>{tip}</li>
              ))}
            </ul>
          </div>
        )}
      </div>
      
      <div className="error-footer">
        <button className="retry-button" onClick={onClose}>
          Fermer et réessayer
        </button>
      </div>
    </div>
  );
};

export default BusErrorHandler;
