"use client"

import { useState, useEffect } from "react"
import { FaBus, FaTimes, FaPlus, FaInfo } from "react-icons/fa"
import { createBus } from "../../api/bus"

const AddBusForm = ({ onSuccess, onCancel, stations }) => {
  const [formData, setFormData] = useState({
    numero: "",
    matricule: "",
    capacite: 10,
    type: "grand bus",
    statut: "disponible",
    station_depart: "",
    station_arrivee: "",
    trajet: [],
    ligne_id: "default" // Valeur par défaut pour satisfaire la validation
  })

  const [loading, setLoading] = useState(false)
  const [error, setError] = useState(null)
  const [validationErrors, setValidationErrors] = useState({})
  const [stationToAdd, setStationToAdd] = useState("")
  const [stationPosition, setStationPosition] = useState(1) // Position par défaut

  // Filtrer les stations qui ne sont pas déjà le départ ou l'arrivée
  const availableStations = stations ? stations.filter(station => 
    station._id !== formData.station_depart && 
    station._id !== formData.station_arrivee &&
    !formData.trajet.some(s => 
      (s.id && s.id === station._id) || 
      (s._id && s._id === station._id) ||
      (typeof s === 'string' && s === station._id)
    )
  ) : []

  useEffect(() => {
    // Initialiser le trajet avec les stations de départ et d'arrivée
    updateTrajetWithStations()
  }, [formData.station_depart, formData.station_arrivee])

  const handleChange = (e) => {
    const { name, value } = e.target
    setFormData((prev) => ({
      ...prev,
      [name]: name === "capacite" ? Number.parseInt(value) || 10 : value,
    }))

    // Effacer l'erreur de validation pour ce champ
    if (validationErrors[name]) {
      setValidationErrors((prev) => ({
        ...prev,
        [name]: null,
      }))
    }
  }

  const validateForm = () => {
    const errors = {}

    // Validation du numéro
    if (!formData.numero.trim()) {
      errors.numero = "Le numéro du bus est obligatoire"
    }

    // Validation du matricule (6-10 caractères alphanumériques en majuscules)
    if (!formData.matricule.trim()) {
      errors.matricule = "Le matricule est obligatoire"
    } else if (!/^[A-Z0-9]{6,10}$/.test(formData.matricule.toUpperCase())) {
      errors.matricule = "Le matricule doit contenir 6 à 10 caractères alphanumériques en majuscules"
    }

    // Validation de la capacité (minimum 10)
    if (formData.capacite < 10) {
      errors.capacite = "La capacité doit être d'au moins 10 passagers"
    }

    // Validation des stations (obligatoires)
    if (!formData.station_depart) {
      errors.station_depart = "La station de départ est obligatoire"
    }

    if (!formData.station_arrivee) {
      errors.station_arrivee = "La station d'arrivée est obligatoire"
    }

    // Vérifier que le trajet contient au moins les stations de départ et d'arrivée
    if (formData.trajet.length < 2) {
      errors.trajet = "Le trajet doit contenir au moins les stations de départ et d'arrivée"
    }

    setValidationErrors(errors)
    return Object.keys(errors).length === 0
  }

  const handleSubmit = async (e) => {
    e.preventDefault()

    // Valider le formulaire
    if (!validateForm()) {
      return
    }

    setLoading(true)
    setError(null)

    try {
      // S'assurer que le trajet contient des objets avec les IDs corrects
      const trajet = formData.trajet.map(station => {
        // Si la station est déjà un ID, la retourner
        if (typeof station === 'string') return station;
        // Si la station est un objet avec un id, retourner l'id
        if (station.id) return station.id;
        // Si la station est un objet avec un _id, retourner le _id
        if (station._id) return station._id;
        // Sinon retourner la station telle quelle
        return station;
      });

      // Préparer les données dans le format attendu par l'API
      const busDataToSubmit = {
        ...formData,
        capacite: Number.parseInt(formData.capacite),
        matricule: formData.matricule.toUpperCase(),
        trajet: trajet,
        ligne_id: formData.ligne_id // Assurez-vous d'inclure ce champ
      }

      console.log("Données à envoyer:", busDataToSubmit)

      // Appel à l'API pour créer le bus
      const newBus = await createBus(busDataToSubmit)

      // Notification de succès et appel à onSuccess
      onSuccess(newBus)
    } catch (err) {
      console.error("Erreur lors de la création du bus:", err)
      console.error("Détails de l'erreur:", err.response ? err.response.data : err)
      
      let errorMessage = "Une erreur est survenue lors de la création du bus";
      
      if (err.response && err.response.data) {
        // Si l'erreur contient des détails spécifiques
        errorMessage = typeof err.response.data === 'string' 
          ? err.response.data 
          : JSON.stringify(err.response.data);
      } else if (err.message) {
        errorMessage = err.message;
      }
      
      setError(errorMessage);
    } finally {
      setLoading(false)
    }
  }

  // Fonction pour ajouter les stations de départ et d'arrivée au trajet
  const updateTrajetWithStations = () => {
    let newTrajet = []
    
    // Ajouter la station de départ si elle est définie
    if (formData.station_depart) {
      const departStation = stations.find((station) => station._id === formData.station_depart)
      if (departStation) {
        newTrajet.push({
          id: departStation._id,
          nom: departStation.nom,
          code: departStation.code || "",
        })
      }
    }
    
    // Conserver uniquement les stations intermédiaires dans le trajet existant
    // Pour garder l'ordre déjà établi
    if (formData.trajet.length > 0) {
      const stationsMilieu = formData.trajet.filter(station => {
        const stationId = station.id || station._id || station;
        return stationId !== formData.station_depart && stationId !== formData.station_arrivee;
      });
      
      newTrajet = [...newTrajet, ...stationsMilieu];
    }
    
    // Ajouter la station d'arrivée si elle est définie
    if (formData.station_arrivee) {
      const arriveeStation = stations.find((station) => station._id === formData.station_arrivee)
      if (arriveeStation) {
        newTrajet.push({
          id: arriveeStation._id,
          nom: arriveeStation.nom,
          code: arriveeStation.code || "",
        })
      }
    }
    
    setFormData(prev => ({
      ...prev,
      trajet: newTrajet
    }));
  }

  // Gérer le changement des stations de départ ou d'arrivée
  const handleStationChange = (e) => {
    const { name, value } = e.target
    setFormData((prev) => ({
      ...prev,
      [name]: value,
    }))
  }
  
  // Ajouter une station intermédiaire au trajet
  const addStationToTrajet = () => {
    if (!stationToAdd) return;
    
    const stationToAddObj = stations.find(station => station._id === stationToAdd);
    if (!stationToAddObj) return;
    
    const newStation = {
      id: stationToAddObj._id,
      nom: stationToAddObj.nom,
      code: stationToAddObj.code || "",
    };
    
    // Créer une copie du trajet actuel
    const newTrajet = [...formData.trajet];
    
    // Insérer la nouvelle station à la position spécifiée 
    // (en tenant compte que les indices commencent à 0)
    // Mais on affiche à l'utilisateur des positions commençant à 1
    const insertPosition = Math.min(stationPosition, newTrajet.length);
    newTrajet.splice(insertPosition, 0, newStation);
    
    setFormData(prev => ({
      ...prev,
      trajet: newTrajet
    }));
    
    // Réinitialiser le sélecteur
    setStationToAdd("");
  }
  
  // Supprimer une station du trajet
  const removeStationFromTrajet = (indexToRemove) => {
    // Ne pas permettre de supprimer la station de départ (index 0) ou d'arrivée (dernier index)
    if (indexToRemove === 0 || indexToRemove === formData.trajet.length - 1) {
      return;
    }
    
    const newTrajet = formData.trajet.filter((_, index) => index !== indexToRemove);
    
    setFormData(prev => ({
      ...prev,
      trajet: newTrajet
    }));
  }
  
  // Générer les options de position pour insérer une nouvelle station
  const generatePositionOptions = () => {
    const options = [];
    // Position 1 = après la station de départ
    // Position trajet.length - 1 = avant la station d'arrivée
    for (let i = 1; i < formData.trajet.length; i++) {
      options.push(
        <option key={i} value={i}>
          {i} - Entre {formData.trajet[i-1].nom} et {formData.trajet[i].nom}
        </option>
      );
    }
    return options;
  }

  return (
    <div className="modal-container" style={{ width: '100%' }}>
      <div className="modal-header" style={{ width: '100%' }}>
        <h2>
          <FaBus className="icon" />
          Ajouter un nouveau bus
        </h2>
        <button className="close-button" onClick={onCancel}>
          <FaTimes />
        </button>
      </div>

      <form onSubmit={handleSubmit} style={{ width: '100%' }}>
        <div className="modal-body" style={{ width: '100%' }}>
          {error && (
            <div className="error-message">
              <FaInfo /> {error}
            </div>
          )}

          <div className="form-row">
            <div className="form-group">
              <label htmlFor="numero">Numéro *</label>
              <input
                type="text"
                id="numero"
                name="numero"
                value={formData.numero}
                onChange={handleChange}
                className={validationErrors.numero ? "error-input" : ""}
                required
              />
              {validationErrors.numero && <div className="field-error">{validationErrors.numero}</div>}
              <div className="form-hint">Numéro d'identification du bus</div>
            </div>

            <div className="form-group">
              <label htmlFor="matricule">Matricule *</label>
              <input
                type="text"
                id="matricule"
                name="matricule"
                value={formData.matricule}
                onChange={handleChange}
                className={validationErrors.matricule ? "error-input" : ""}
                placeholder="Ex: TUN1234"
                required
              />
              {validationErrors.matricule && <div className="field-error">{validationErrors.matricule}</div>}
              <div className="form-hint">Format: 6 à 10 caractères alphanumériques en majuscules</div>
            </div>
          </div>

          <div className="form-row">
            <div className="form-group">
              <label htmlFor="capacite">Capacité *</label>
              <input
                type="number"
                id="capacite"
                name="capacite"
                value={formData.capacite}
                onChange={handleChange}
                className={validationErrors.capacite ? "error-input" : ""}
                min="10"
                required
              />
              {validationErrors.capacite && <div className="field-error">{validationErrors.capacite}</div>}
              <div className="form-hint">Nombre minimum de passagers: 25</div>
            </div>

            <div className="form-group">
              <label htmlFor="type">Type *</label>
              <select id="type" name="type" value={formData.type} onChange={handleChange} required>
                <option value="grand bus">Grand bus</option>
                <option value="mini bus">Mini bus</option>
                <option value="bus articulé">Bus articulé</option>
              </select>
            </div>

            <div className="form-group">
              <label htmlFor="statut">Statut</label>
              <select id="statut" name="statut" value={formData.statut} onChange={handleChange}>
                <option value="disponible">Disponible</option>
                <option value="en maintenance">En maintenance</option>
                <option value="hors service">Hors service</option>
              </select>
            </div>
          </div>

          <div className="form-row">
            <div className="form-group">
              <label htmlFor="station_depart">Station de départ *</label>
              <select
                id="station_depart"
                name="station_depart"
                value={formData.station_depart}
                onChange={handleStationChange}
                className={validationErrors.station_depart ? "error-input" : ""}
                required
              >
                <option value="">Sélectionner une station</option>
                {stations &&
                  stations.map((station) => (
                    <option key={station._id} value={station._id}>
                      {station.nom} ({station.code})
                    </option>
                  ))}
              </select>
              {validationErrors.station_depart && <div className="field-error">{validationErrors.station_depart}</div>}
            </div>

            <div className="form-group">
              <label htmlFor="station_arrivee">Station d'arrivée *</label>
              <select
                id="station_arrivee"
                name="station_arrivee"
                value={formData.station_arrivee}
                onChange={handleStationChange}
                className={validationErrors.station_arrivee ? "error-input" : ""}
                required
              >
                <option value="">Sélectionner une station</option>
                {stations &&
                  stations.map((station) => (
                    <option key={station._id} value={station._id}>
                      {station.nom} ({station.code})
                    </option>
                  ))}
              </select>
              {validationErrors.station_arrivee && (
                <div className="field-error">{validationErrors.station_arrivee}</div>
              )}
            </div>
          </div>

          {/* Nouvelle section pour gérer le trajet */}
          <div className="form-section">
            <h3>Trajet du bus</h3>
            
            <div className="form-row">
              <div className="form-group full-width">
                <label>Trajet actuel</label>
                <div className="trajet-preview">
                  {formData.trajet.length > 0 ? (
                    <ol className="trajet-list numbered">
                      {formData.trajet.map((station, index) => (
                        <li key={index} className={`trajet-station ${index === 0 ? 'depart' : index === formData.trajet.length - 1 ? 'arrivee' : 'intermediaire'}`}>
                          <span className="station-info">
                            {station.nom} ({station.code})
                            {index !== 0 && index !== formData.trajet.length - 1 && (
                              <button 
                                type="button"
                                className="remove-station"
                                onClick={() => removeStationFromTrajet(index)}
                                title="Supprimer cette station"
                              >
                                <FaTimes />
                              </button>
                            )}
                          </span>
                          {index < formData.trajet.length - 1 && <span className="trajet-arrow">→</span>}
                        </li>
                      ))}
                    </ol>
                  ) : (
                    <p className="trajet-empty">Sélectionnez d'abord les stations de départ et d'arrivée</p>
                  )}
                </div>
                {validationErrors.trajet && <div className="field-error">{validationErrors.trajet}</div>}
              </div>
            </div>

            {/* Ajouter une station intermédiaire */}
            {formData.station_depart && formData.station_arrivee && (
              <div className="form-row">
                <div className="form-group">
                  <label htmlFor="stationToAdd">Ajouter une station</label>
                  <select
                    id="stationToAdd"
                    value={stationToAdd}
                    onChange={(e) => setStationToAdd(e.target.value)}
                  >
                    <option value="">Sélectionner une station</option>
                    {availableStations.map((station) => (
                      <option key={station._id} value={station._id}>
                        {station.nom} ({station.code})
                      </option>
                    ))}
                  </select>
                </div>
                
                <div className="form-group">
                  <label htmlFor="stationPosition">Position</label>
                  <select
                    id="stationPosition"
                    value={stationPosition}
                    onChange={(e) => setStationPosition(parseInt(e.target.value))}
                    disabled={formData.trajet.length < 2}
                  >
                    {generatePositionOptions()}
                  </select>
                </div>
                
                <div className="form-group add-button-container">
                  <button
                    type="button"
                    className="add-station-button"
                    onClick={addStationToTrajet}
                    disabled={!stationToAdd}
                  >
                    <FaPlus /> Ajouter au trajet
                  </button>
                </div>
              </div>
            )}
          </div>

        </div>

        <div className="modal-footer" style={{ width: '100%' }}>
          <button type="button" className="cancel-button" onClick={onCancel}>
            Annuler
          </button>
          <button type="submit" className="submit-button" disabled={loading}>
            {loading ? "Création en cours..." : "Créer le bus"}
          </button>
        </div>
      </form>
    
    </div>
  )
}

export default AddBusForm