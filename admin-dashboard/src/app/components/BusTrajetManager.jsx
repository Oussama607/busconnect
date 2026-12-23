"use client"

import { useState, useEffect } from "react"
import { FaBus, FaTimes, FaPlus, FaArrowUp, FaArrowDown, FaExchangeAlt, FaSync } from "react-icons/fa"
import { updateBus, getBusDetails } from "../../api/bus"

const BusTrajetManager = ({ busId, initialData, stations, onClose }) => {
  const [bus, setBus] = useState(initialData || null)
  const [loading, setLoading] = useState(false)
  const [error, setError] = useState(null)
  const [stationToAdd, setStationToAdd] = useState("")
  const [stationPosition, setStationPosition] = useState(1) // Position par défaut
  const [successMessage, setSuccessMessage] = useState(null)

  // Fonction pour obtenir le nom d'une station à partir de son ID
  const getStationNameById = (stationId) => {
    // Si la station est déjà un objet avec un nom, retourner ce nom
    if (typeof stationId === 'object' && stationId !== null) {
      if (stationId.nom) return stationId.nom;
      if (stationId.name) return stationId.name;
    }
    
    // Si c'est une chaîne qui ressemble à un ID MongoDB (24 caractères hexadécimaux)
    if (typeof stationId === 'string' && /^[0-9a-f]{24}$/i.test(stationId)) {
      // Chercher dans les stations
      const foundStation = stations?.find(s => s._id === stationId || s.id === stationId);
      if (foundStation) {
        return foundStation.nom;
      }
      // Si on ne trouve pas la station, retourner un format plus lisible de l'ID
      return `Station #${stationId.substring(0, 6)}...`;
    }
    
    // Si c'est une chaîne mais pas un ID, c'est probablement déjà le nom
    if (typeof stationId === 'string' && stationId !== "Station inconnue") {
      return stationId;
    }
    
    // Fallback
    return "Station inconnue";
  };

  // Fonction pour obtenir le code d'une station à partir de son ID
  const getStationCodeById = (stationId) => {
    // Si la station est un objet avec un code, retourner ce code
    if (typeof stationId === 'object' && stationId !== null && stationId.code) {
      return stationId.code;
    }
    
    // Si c'est une chaîne qui ressemble à un ID MongoDB
    if (typeof stationId === 'string' && /^[0-9a-f]{24}$/i.test(stationId)) {
      // Chercher dans les stations
      const foundStation = stations?.find(s => s._id === stationId || s.id === stationId);
      if (foundStation && foundStation.code) {
        return foundStation.code;
      }
    }
    
    // Fallback
    return "N/A";
  };

  // Récupérer les détails du bus si initialData n'est pas fourni
  useEffect(() => {
    if (!initialData && busId) {
      fetchBusDetails()
    }
  }, [busId, initialData])

  const fetchBusDetails = async () => {
    try {
      setLoading(true)
      const data = await getBusDetails(busId)
      
      // S'assurer que le trajet contient des objets avec des noms et pas seulement des IDs
      if (data.trajet && Array.isArray(data.trajet)) {
        data.trajet = data.trajet.map(station => {
          // Si c'est déjà un objet avec un nom, le garder tel quel
          if (typeof station === 'object' && station !== null && station.nom) {
            return station;
          }
          
          // Si c'est un ID ou une chaîne, créer un objet avec le nom trouvé
          let stationId = typeof station === 'object' && station !== null ? 
                          (station.id || station._id) : station;
          
          return {
            id: stationId,
            nom: getStationNameById(stationId),
            code: getStationCodeById(stationId)
          };
        });
      }
      
      setBus(data)
    } catch (err) {
      console.error("Erreur lors de la récupération des détails du bus:", err)
      setError("Impossible de récupérer les détails du bus. " + err.message)
    } finally {
      setLoading(false)
    }
  }

  // Filtrer les stations qui ne sont pas déjà dans le trajet
  const availableStations = stations ? stations.filter((station) => {
    if (!bus?.trajet) return true
    
    return !bus.trajet.some(
      (s) =>
        (s.id && s.id === station._id) ||
        (s._id && s._id === station._id) ||
        (typeof s === "string" && s === station._id)
    )
  }) : []

  // Ajouter une station au trajet
  const addStationToTrajet = async () => {
    if (!stationToAdd) return
    
    try {
      setLoading(true)
      setError(null)
      
      const stationToAddObj = stations.find((station) => station._id === stationToAdd)
      if (!stationToAddObj) {
        throw new Error("Station introuvable")
      }
      
      const newStation = {
        id: stationToAddObj._id,
        nom: stationToAddObj.nom,
        code: stationToAddObj.code || "",
      }
      
      // Créer une copie du trajet actuel
      const newTrajet = [...(bus.trajet || [])]
      
      // Insérer la nouvelle station à la position spécifiée
      const insertPosition = Math.min(stationPosition, newTrajet.length)
      newTrajet.splice(insertPosition, 0, newStation)
      
      // Extraire les IDs pour l'API
      const trajetIds = newTrajet.map(station => 
        typeof station === 'string' ? station : (station.id || station._id)
      );
      
      // Mettre à jour le bus avec le nouveau trajet
      const updatedBus = await updateBus(busId, {
        ...bus,
        trajet: trajetIds,
      })
      
      // Reformater le trajet avec les noms pour l'affichage
      if (updatedBus.trajet) {
        updatedBus.trajet = updatedBus.trajet.map(station => {
          const stationId = typeof station === 'object' ? (station.id || station._id) : station;
          return {
            id: stationId,
            nom: getStationNameById(stationId),
            code: getStationCodeById(stationId)
          };
        });
      }
      
      setBus(updatedBus)
      setSuccessMessage("Station ajoutée avec succès")
      // Réinitialiser le sélecteur
      setStationToAdd("")
      
      // Réinitialiser le message de succès après 3 secondes
      setTimeout(() => {
        setSuccessMessage(null)
      }, 3000)
    } catch (err) {
      console.error("Erreur lors de l'ajout de la station:", err)
      setError("Impossible d'ajouter la station. " + err.message)
    } finally {
      setLoading(false)
    }
  }
  
  // Supprimer une station du trajet
  const removeStationFromTrajet = async (indexToRemove) => {
    // Ne pas permettre de supprimer la station de départ (index 0) ou d'arrivée (dernier index)
    if (indexToRemove === 0 || indexToRemove === bus.trajet.length - 1) {
      setError("Vous ne pouvez pas supprimer les stations de départ ou d'arrivée")
      return
    }
    
    try {
      setLoading(true)
      setError(null)
      
      // Créer une copie du trajet avant modification
      const newTrajet = [...bus.trajet].filter((_, index) => index !== indexToRemove)
      
      // Extraire les IDs pour l'API
      const trajetIds = newTrajet.map(station => 
        typeof station === 'string' ? station : (station.id || station._id)
      );
      
      // Mettre à jour le bus avec le nouveau trajet
      const updatedBus = await updateBus(busId, {
        ...bus,
        trajet: trajetIds,
      })
      
      // Reformater le trajet avec les noms pour l'affichage
      if (updatedBus.trajet) {
        updatedBus.trajet = updatedBus.trajet.map(station => {
          const stationId = typeof station === 'object' ? (station.id || station._id) : station;
          return {
            id: stationId,
            nom: getStationNameById(stationId),
            code: getStationCodeById(stationId)
          };
        });
      }
      
      setBus(updatedBus)
      setSuccessMessage("Station supprimée avec succès")
      
      // Réinitialiser le message de succès après 3 secondes
      setTimeout(() => {
        setSuccessMessage(null)
      }, 3000)
    } catch (err) {
      console.error("Erreur lors de la suppression de la station:", err)
      setError("Impossible de supprimer la station. " + err.message)
    } finally {
      setLoading(false)
    }
  }
  
  // Déplacer une station vers le haut dans le trajet
  const moveStationUp = async (index) => {
    // Ne pas permettre de déplacer la station de départ (index 0)
    if (index <= 1) {
      setError("Vous ne pouvez pas déplacer la station de départ")
      return
    }
    
    try {
      setLoading(true)
      setError(null)
      
      // Créer une copie du trajet avant modification
      const newTrajet = [...bus.trajet]
      
      // Échanger avec la station précédente
      const temp = newTrajet[index]
      newTrajet[index] = newTrajet[index - 1]
      newTrajet[index - 1] = temp
      
      // Extraire les IDs pour l'API
      const trajetIds = newTrajet.map(station => 
        typeof station === 'string' ? station : (station.id || station._id)
      );
      
      // Mettre à jour le bus avec le nouveau trajet
      const updatedBus = await updateBus(busId, {
        ...bus,
        trajet: trajetIds,
      })
      
      // Reformater le trajet avec les noms pour l'affichage
      if (updatedBus.trajet) {
        updatedBus.trajet = updatedBus.trajet.map(station => {
          const stationId = typeof station === 'object' ? (station.id || station._id) : station;
          return {
            id: stationId,
            nom: getStationNameById(stationId),
            code: getStationCodeById(stationId)
          };
        });
      }
      
      setBus(updatedBus)
      setSuccessMessage("Ordre du trajet modifié avec succès")
      
      // Réinitialiser le message de succès après 3 secondes
      setTimeout(() => {
        setSuccessMessage(null)
      }, 3000)
    } catch (err) {
      console.error("Erreur lors du déplacement de la station:", err)
      setError("Impossible de modifier l'ordre du trajet. " + err.message)
    } finally {
      setLoading(false)
    }
  }
  
  // Déplacer une station vers le bas dans le trajet
  const moveStationDown = async (index) => {
    // Ne pas permettre de déplacer la station d'arrivée (dernier index)
    if (index >= bus.trajet.length - 2) {
      setError("Vous ne pouvez pas déplacer la station d'arrivée")
      return
    }
    
    try {
      setLoading(true)
      setError(null)
      
      // Créer une copie du trajet avant modification
      const newTrajet = [...bus.trajet]
      
      // Échanger avec la station suivante
      const temp = newTrajet[index]
      newTrajet[index] = newTrajet[index + 1]
      newTrajet[index + 1] = temp
      
      // Extraire les IDs pour l'API
      const trajetIds = newTrajet.map(station => 
        typeof station === 'string' ? station : (station.id || station._id)
      );
      
      // Mettre à jour le bus avec le nouveau trajet
      const updatedBus = await updateBus(busId, {
        ...bus,
        trajet: trajetIds,
      })
      
      // Reformater le trajet avec les noms pour l'affichage
      if (updatedBus.trajet) {
        updatedBus.trajet = updatedBus.trajet.map(station => {
          const stationId = typeof station === 'object' ? (station.id || station._id) : station;
          return {
            id: stationId,
            nom: getStationNameById(stationId),
            code: getStationCodeById(stationId)
          };
        });
      }
      
      setBus(updatedBus)
      setSuccessMessage("Ordre du trajet modifié avec succès")
      
      // Réinitialiser le message de succès après 3 secondes
      setTimeout(() => {
        setSuccessMessage(null)
      }, 3000)
    } catch (err) {
      console.error("Erreur lors du déplacement de la station:", err)
      setError("Impossible de modifier l'ordre du trajet. " + err.message)
    } finally {
      setLoading(false)
    }
  }
  
  // Inverser le sens du trajet
  const invertTrajet = async () => {
    try {
      setLoading(true);
      setError(null);
      
      if (!bus.trajet || bus.trajet.length < 2) {
        throw new Error("Le trajet doit contenir au moins deux stations pour être inversé");
      }
      
      // Créer une copie du trajet et l'inverser
      const newTrajet = [...bus.trajet].reverse();
      
      // Extraire les IDs pour l'API
      const trajetIds = newTrajet.map(station => 
        typeof station === 'string' ? station : (station.id || station._id)
      );
      
      // Échanger également les stations de départ et d'arrivée
      const updatedBusData = {
        ...bus,
        station_depart: bus.station_arrivee?._id || bus.station_arrivee,
        station_arrivee: bus.station_depart?._id || bus.station_depart,
        trajet: trajetIds
      };
      
      // Mettre à jour le bus avec le trajet inversé
      const updatedBus = await updateBus(busId, updatedBusData);
      
      // Reformater le trajet avec les noms pour l'affichage
      if (updatedBus.trajet) {
        updatedBus.trajet = updatedBus.trajet.map(station => {
          const stationId = typeof station === 'object' ? (station.id || station._id) : station;
          return {
            id: stationId,
            nom: getStationNameById(stationId),
            code: getStationCodeById(stationId)
          };
        });
      }
      
      setBus(updatedBus);
      setSuccessMessage("Trajet inversé avec succès");
      
      // Réinitialiser le message de succès après 3 secondes
      setTimeout(() => {
        setSuccessMessage(null);
      }, 3000);
    } catch (err) {
      console.error("Erreur lors de l'inversion du trajet:", err);
      setError("Impossible d'inverser le trajet: " + err.message);
    } finally {
      setLoading(false);
    }
  };
  
  // Générer les options de position pour insérer une nouvelle station
  const generatePositionOptions = () => {
    if (!bus?.trajet || bus.trajet.length < 2) {
      return [<option key={1} value={1}>1 - Après la station de départ</option>]
    }
    
    const options = []
    
    // Position 1 = après la station de départ
    for (let i = 1; i < bus.trajet.length; i++) {
      options.push(
        <option key={i} value={i}>
          {i} - {i === 1 ? "Après" : "Entre"} {bus.trajet[i-1].nom} 
          {i > 1 && ` et ${bus.trajet[i].nom}`}
          {i === bus.trajet.length - 1 && " (Avant la station d'arrivée)"}
        </option>
      )
    }
    
    return options
  }

  if (loading && !bus) {
    return (
      <div className="modal-container">
        <div className="loading-spinner"></div>
        <p>Chargement des détails du bus...</p>
      </div>
    )
  }

  if (error && !bus) {
    return (
      <div className="modal-container">
        <div className="error-message">{error}</div>
        <button className="cancel-button" onClick={onClose}>
          Fermer
        </button>
      </div>
    )
  }

  if (!bus) {
    return (
      <div className="modal-container">
        <div className="error-message">Impossible de récupérer les informations du bus</div>
        <button className="cancel-button" onClick={onClose}>
          Fermer
        </button>
      </div>
    )
  }

  return (
    <div className="modal-container large-modal">
      <div className="modal-header">
        <h2>
          <FaBus className="icon" />
          Gestion du trajet - Bus {bus.numero} ({bus.matricule})
        </h2>
        <button className="close-button" onClick={onClose}>
          <FaTimes />
        </button>
      </div>

      <div className="modal-body">
        {error && <div className="error-message">{error}</div>}
        {successMessage && <div className="success-message">{successMessage}</div>}

        <div className="trajet-info-header">
          <div className="trajet-info-item">
            <span className="label">Station de départ:</span>
            <span className="value">
              {getStationNameById(bus.station_depart)}
            </span>
          </div>
          <div className="trajet-info-item">
            <span className="label">Station d'arrivée:</span>
            <span className="value">
              {getStationNameById(bus.station_arrivee)}
            </span>
          </div>
          <div className="trajet-info-item">
            <span className="label">Nombre de stations:</span>
            <span className="value">{bus.trajet ? bus.trajet.length : 0}</span>
          </div>
        </div>

        <div className="form-section">
          <h3>Trajet actuel</h3>
          
          {bus.trajet && bus.trajet.length > 0 ? (
            <div className="trajet-container">
              <div className="trajet-visualizer">
                {bus.trajet.map((station, index) => (
                  <div 
                    key={index} 
                    className={`trajet-station-card ${
                      index === 0 
                        ? "depart" 
                        : index === bus.trajet.length - 1 
                          ? "arrivee" 
                          : "intermediaire"
                    }`}
                  >
                    <div className="station-number">{index + 1}</div>
                    <div className="station-content">
                      <div className="station-name">
                        {getStationNameById(station)}
                      </div>
                      <div className="station-code">
                        {getStationCodeById(station)}
                      </div>
                      
                      {/* Actions pour les stations intermédiaires uniquement */}
                      {index !== 0 && index !== bus.trajet.length - 1 && (
                        <div className="station-actions">
                          <button 
                            className="action-button" 
                            onClick={() => moveStationUp(index)}
                            disabled={index <= 1 || loading}
                            title="Déplacer vers le haut"
                          >
                            <FaArrowUp />
                          </button>
                          <button 
                            className="action-button" 
                            onClick={() => moveStationDown(index)}
                            disabled={index >= bus.trajet.length - 2 || loading}
                            title="Déplacer vers le bas"
                          >
                            <FaArrowDown />
                          </button>
                          <button 
                            className="action-button delete" 
                            onClick={() => removeStationFromTrajet(index)}
                            disabled={loading}
                            title="Supprimer la station"
                          >
                            <FaTimes />
                          </button>
                        </div>
                      )}
                    </div>
                    
                    {/* Flèche de connexion sauf pour la dernière station */}
                    {index < bus.trajet.length - 1 && (
                      <div className="station-connector">
                        <div className="connector-line"></div>
                        <div className="connector-arrow">→</div>
                      </div>
                    )}
                  </div>
                ))}
              </div>
            </div>
          ) : (
            <div className="no-trajet-message">
              <p>Aucun trajet défini pour ce bus.</p>
              <p>Veuillez d'abord définir les stations de départ et d'arrivée dans les informations du bus.</p>
            </div>
          )}
        </div>

        {/* Ajouter une station intermédiaire */}
        {bus.trajet && bus.trajet.length >= 2 && (
          <div className="form-section">
            <h3>Ajouter une station au trajet</h3>
            
            <div className="form-row">
              {/* Sélecteur de station à ajouter - C'est l'élément qui manquait */}
              <div className="form-group flex-2">
                <label htmlFor="stationToAdd">Station à ajouter</label>
                <select
                  id="stationToAdd"
                  value={stationToAdd}
                  onChange={(e) => setStationToAdd(e.target.value)}
                  disabled={loading || availableStations.length === 0}
                >
                  <option value="">Sélectionner une station</option>
                  {availableStations.map((station) => (
                    <option key={station._id} value={station._id}>
                      {station.nom} {station.code ? `(${station.code})` : ''}
                    </option>
                  ))}
                </select>
                {availableStations.length === 0 && (
                  <p className="helper-text">Aucune station disponible à ajouter.</p>
                )}
              </div>

              <div className="form-group flex-2">
                <label htmlFor="stationPosition">Position dans le trajet</label>
                <select
                  id="stationPosition"
                  value={stationPosition}
                  onChange={(e) => setStationPosition(parseInt(e.target.value))}
                  disabled={loading || bus.trajet.length < 2}
                >
                  {generatePositionOptions()}
                </select>
              </div>
              
              <div className="form-group add-button-container">
                <button
                  type="button"
                  className="add-button"
                  onClick={addStationToTrajet}
                  disabled={!stationToAdd || loading}
                  style={{
                    backgroundColor: "#38a169",
                    color: "white",
                    padding: "0.75rem 1.5rem",
                    borderRadius: "0.375rem",
                    fontWeight: "600",
                    fontSize: "1rem",
                    boxShadow: "0 4px 6px -1px rgba(0, 0, 0, 0.1)",
                    display: "flex",
                    alignItems: "center",
                    gap: "0.5rem"
                  }}
                >
                  <FaPlus /> Ajouter
                </button>
              </div>
            </div>
          </div>
        )}

        <div className="trajet-actions">
          <button
            type="button"
            className="refresh-button"
            onClick={fetchBusDetails}
            disabled={loading}
          >
            <FaSync /> Actualiser
          </button>
          <button
            type="button"
            className="invert-button"
            onClick={() => {
              if (window.confirm("Voulez-vous inverser le sens du trajet ? Cette action va intervertir la station de départ et d'arrivée, et inverser l'ordre des stations intermédiaires.")) {
                invertTrajet();
              }
            }}
            disabled={loading || !bus.trajet || bus.trajet.length < 3}
            title="Inverser le sens du trajet (départ devient arrivée et vice-versa)"
            style={{
              backgroundColor: "#3182ce",
              color: "white",
              padding: "0.75rem 1.5rem",
              borderRadius: "0.375rem",
              fontWeight: "600",
              fontSize: "1rem",
              boxShadow: "0 4px 6px -1px rgba(0, 0, 0, 0.1)"
            }}
          >
            <FaExchangeAlt /> Inverser le sens
          </button>
        </div>
      </div>

      <div className="modal-footer">
        <button type="button" className="cancel-button" onClick={onClose} style={{ fontSize: "1rem", padding: "0.75rem 1.5rem" }}>
          Fermer
        </button>
      </div>
    </div>
  )
}

export default BusTrajetManager