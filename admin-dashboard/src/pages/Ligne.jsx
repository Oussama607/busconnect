import React, { useEffect, useState } from 'react';
import { 
  Box, Typography, TextField, Button, 
  Table, TableBody, TableCell, TableContainer, 
  TableHead, TableRow, Paper, Alert, 
  CircularProgress, Select, MenuItem, 
  FormControl, InputLabel, IconButton,
  Tooltip, Dialog, DialogTitle, DialogContent, 
  DialogActions, useTheme
} from '@mui/material';
import { 
  Edit as EditIcon, 
  Delete as DeleteIcon,
  Search as SearchIcon,
  Add as AddIcon,
  ColorLens as ColorLensIcon
} from '@mui/icons-material';
import { getLignes, createLigne, updateLigne, deleteLigne } from '../api/ligne';
import { ChromePicker } from 'react-color';
import Notification from '../app/components/Notification';

const Ligne = () => {
  const theme = useTheme();
  const [lignes, setLignes] = useState([]);
  const [nom, setNom] = useState('');
  const [numero, setNumero] = useState(''); // Nouveau champ
  const [statut, setStatut] = useState('active');
  const [couleur, setCouleur] = useState('#2c71b8');
  const [showColorPicker, setShowColorPicker] = useState(false);
  const [openDialog, setOpenDialog] = useState(false);
  const [editId, setEditId] = useState(null);
  const [searchTerm, setSearchTerm] = useState('');
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState(null);
  const [notification, setNotification] = useState({ message: '', type: '', show: false });

  // Fonction pour récupérer les lignes depuis l'API
  const fetchLignes = async () => {
    try {
      setLoading(true);
      setError(null);
      const data = await getLignes();
      setLignes(data);
    } catch (err) {
      console.error('Erreur lors de la récupération des lignes:', err);
      setError(err.message || 'Une erreur est survenue lors du chargement des lignes');
    } finally {
      setLoading(false);
    }
  };

  // Charger les lignes au chargement du composant
  useEffect(() => {
    fetchLignes();
  }, []);

  // Filtrer les lignes en fonction du terme de recherche
  const filteredLignes = lignes.filter(ligne => 
    ligne.nom?.toLowerCase().includes(searchTerm.toLowerCase()) || 
    ligne.numero?.toLowerCase().includes(searchTerm.toLowerCase())
  );

  const showNotification = (message, type) => {
    setNotification({ message, type, show: true });
    setTimeout(() => {
      setNotification({ message: '', type: '', show: false });
    }, 3000);
  };

  const handleSubmit = async (e) => {
    e.preventDefault();
    try {
      if (editId) {
        await updateLigne(editId, { 
          nom, 
          numero,  // Ajouter le numéro
          statut, 
          couleur 
        });
        showNotification('Ligne mise à jour avec succès', 'success');
      } else {
        await createLigne({ 
          nom, 
          numero,  // Ajouter le numéro
          statut, 
          couleur 
        });
        showNotification('Ligne créée avec succès', 'success');
      }
      fetchLignes();
      handleCloseDialog();
    } catch (error) {
      console.error('Erreur lors de la création/mise à jour de la ligne:', error);
      showNotification(error.message || 'Une erreur est survenue', 'error');
    }
  };

  const handleEdit = (ligne) => {
    setNom(ligne.nom);
    setNumero(ligne.numero || '');  // Ajouter la gestion du numéro
    setStatut(ligne.statut);
    setCouleur(ligne.couleur || '#2c71b8');
    setEditId(ligne._id);
    setOpenDialog(true);
  };

  const handleOpenDialog = () => {
    setNom('');
    setNumero('');  // Réinitialiser le numéro
    setStatut('active');
    setCouleur('#2c71b8');
    setEditId(null);
    setOpenDialog(true);
  };

  const handleCloseDialog = () => {
    setOpenDialog(false);
  };

  const handleDelete = async (id) => {
    if (window.confirm('Êtes-vous sûr de vouloir supprimer cette ligne ?')) {
      try {
        await deleteLigne(id);
        showNotification('Ligne supprimée avec succès', 'success');
        fetchLignes();
      } catch (err) {
        console.error('Erreur lors de la suppression de la ligne:', err);
        showNotification(err.message || 'Une erreur est survenue lors de la suppression', 'error');
      }
    }
  };

  // Mise à jour de la table pour inclure le numéro
  return (
    <>
      <Notification 
        message={notification.message}
        type={notification.type}
        onClose={() => setNotification({ message: '', type: '', show: false })}
      />
      <Box sx={{ p: 3 }}>
        <Box sx={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center', mb: 3 }}>
          <Typography variant="h5" component="h1" gutterBottom>
            Gestion des Lignes
          </Typography>
          <Button 
            variant="contained" 
            startIcon={<AddIcon />} 
            onClick={handleOpenDialog}
          >
            Ajouter une ligne
          </Button>
        </Box>

        <Box sx={{ display: 'flex', mb: 3 }}>
          <TextField
            fullWidth
            variant="outlined"
            placeholder="Rechercher une ligne..."
            value={searchTerm}
            onChange={(e) => setSearchTerm(e.target.value)}
            InputProps={{
              startAdornment: <SearchIcon sx={{ mr: 1, color: 'text.secondary' }} />,
            }}
            sx={{ maxWidth: 500 }}
          />
        </Box>

        {error && (
          <Alert severity="error" sx={{ mb: 2 }}>
            {error}
          </Alert>
        )}

        {loading ? (
          <Box sx={{ display: 'flex', justifyContent: 'center', p: 3 }}>
            <CircularProgress />
          </Box>
        ) : (
          <TableContainer component={Paper} sx={{ boxShadow: 1 }}>
            <Table>
              <TableHead sx={{ backgroundColor: '#f8f9fa' }}>
                <TableRow>
                  <TableCell sx={{ fontWeight: 600 }}>Numéro</TableCell>
                  <TableCell sx={{ fontWeight: 600 }}>Nom</TableCell>
                  <TableCell sx={{ fontWeight: 600 }}>Couleur</TableCell>
                  <TableCell sx={{ fontWeight: 600 }}>Statut</TableCell>
                  <TableCell align="right" sx={{ fontWeight: 600 }}>Actions</TableCell>
                </TableRow>
              </TableHead>
              <TableBody>
                {filteredLignes.length === 0 ? (
                  <TableRow>
                    <TableCell colSpan={5} align="center">
                      Aucune ligne trouvée
                    </TableCell>
                  </TableRow>
                ) : (
                  filteredLignes.map((ligne) => (
                    <TableRow 
                      key={ligne._id}
                      hover
                      sx={{ '&:last-child td, &:last-child th': { border: 0 } }}
                    >
                      <TableCell>{ligne.numero || 'N/A'}</TableCell>
                      <TableCell>{ligne.nom}</TableCell>
                      <TableCell>
                        <Box 
                          sx={{ 
                            width: 24, 
                            height: 24, 
                            borderRadius: '50%', 
                            backgroundColor: ligne.couleur || '#ccc',
                            border: '1px solid #ddd'
                          }} 
                        />
                      </TableCell>
                      <TableCell>
                        <Box 
                          sx={{ 
                            px: 1, 
                            py: 0.5, 
                            borderRadius: 1, 
                            display: 'inline-block',
                            backgroundColor: ligne.statut === 'active' ? 'success.light' : 'warning.light',
                            color: ligne.statut === 'active' ? 'success.dark' : 'warning.dark',
                          }}
                        >
                          {ligne.statut === 'active' ? 'Active' : 'Inactive'}
                        </Box>
                      </TableCell>
                      <TableCell align="right">
                        <Tooltip title="Modifier">
                          <IconButton 
                            size="small" 
                            onClick={() => handleEdit(ligne)}
                            sx={{ color: 'primary.main' }}
                          >
                            <EditIcon fontSize="small" />
                          </IconButton>
                        </Tooltip>
                        <Tooltip title="Supprimer">
                          <IconButton 
                            size="small" 
                            onClick={() => handleDelete(ligne._id)}
                            sx={{ color: 'error.main' }}
                          >
                            <DeleteIcon fontSize="small" />
                          </IconButton>
                        </Tooltip>
                      </TableCell>
                    </TableRow>
                  ))
                )}
              </TableBody>
            </Table>
          </TableContainer>
        )}
      </Box>

      {/* Dans le dialogue de création/modification */}
      <Dialog open={openDialog} onClose={handleCloseDialog} maxWidth="sm" fullWidth>
        <DialogTitle>
          {editId ? 'Modifier une ligne' : 'Ajouter une nouvelle ligne'}
        </DialogTitle>
        <DialogContent>
          <TextField
            fullWidth
            label="Numéro de ligne"
            value={numero}
            onChange={(e) => setNumero(e.target.value)}
            sx={{ mb: 2, mt: 2 }}
            placeholder="Exemple: L1, 10, A"
          />
          <TextField
            fullWidth
            label="Nom de la ligne"
            value={nom}
            onChange={(e) => setNom(e.target.value)}
            required
            sx={{ mb: 2 }}
          />
          
          <FormControl fullWidth sx={{ mb: 2 }}>
            <InputLabel>Statut</InputLabel>
            <Select
              value={statut}
              label="Statut"
              onChange={(e) => setStatut(e.target.value)}
            >
              <MenuItem value="active">Active</MenuItem>
              <MenuItem value="inactive">Inactive</MenuItem>
            </Select>
          </FormControl>
          
          <Box sx={{ mb: 2 }}>
            <Typography variant="subtitle2" gutterBottom>
              Couleur
            </Typography>
            <Box sx={{ display: 'flex', alignItems: 'center' }}>
              <Box 
                sx={{ 
                  width: 36, 
                  height: 36, 
                  borderRadius: '4px', 
                  backgroundColor: couleur,
                  border: '1px solid #ddd',
                  cursor: 'pointer',
                  mr: 1
                }}
                onClick={() => setShowColorPicker(!showColorPicker)}
              />
              <TextField
                value={couleur}
                onChange={(e) => setCouleur(e.target.value)}
                size="small"
                sx={{ width: '120px' }}
              />
              <IconButton 
                onClick={() => setShowColorPicker(!showColorPicker)}
                sx={{ ml: 1 }}
              >
                <ColorLensIcon />
              </IconButton>
            </Box>
            {showColorPicker && (
              <Box sx={{ mt: 2, position: 'relative', zIndex: 1 }}>
                <Box 
                  sx={{ 
                    position: 'fixed', 
                    top: 0, 
                    right: 0, 
                    bottom: 0, 
                    left: 0 
                  }} 
                  onClick={() => setShowColorPicker(false)} 
                />
                <ChromePicker 
                  color={couleur} 
                  onChange={(color) => setCouleur(color.hex)} 
                  disableAlpha
                />
              </Box>
            )}
          </Box>
        </DialogContent>
        <DialogActions>
          <Button onClick={handleCloseDialog}>Annuler</Button>
          <Button onClick={handleSubmit} variant="contained" color="primary">
            {editId ? 'Modifier' : 'Ajouter'}
          </Button>
        </DialogActions>
      </Dialog>
    </>
  );
};

export default Ligne;