import React from 'react';
import { Box, Typography } from '@mui/material';

function Footer() {
  return (
    <Box sx={{ p: 2, bgcolor: '#f5f5f5', mt: 'auto' }}>
      <Typography variant="body2" align="center">
        © {new Date().getFullYear()} Copyright © 2025_  Thnyiti. Tous droits réservés.
      </Typography>
    </Box>
  );
}

export default Footer;