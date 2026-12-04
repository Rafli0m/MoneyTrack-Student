import api from './api';

const authService = {
  login: async (email, password) => {
    const response = await api.post('/login', { email, password });
    const { token, user } = response.data;
    localStorage.setItem('token', token);
    localStorage.setItem('user', JSON.stringify(user));
    return response.data;
  },

  register: async (name, email, password, passwordConfirmation) => {
    const response = await api.post('/register', {
      name,
      email,
      password,
      password_confirmation: passwordConfirmation,
    });
    const { token, user } = response.data;
    localStorage.setItem('token', token);
    localStorage.setItem('user', JSON.stringify(user));
    return response.data;
  },

  logout: async () => {
    try {
      await api.post('/logout');
    } catch {
      // Clear local session even if server logout fails
    } finally {
      localStorage.removeItem('token');
      localStorage.removeItem('user');
    }
  },

  getUser: async () => {
    const response = await api.get('/user');
    return response.data;
  },
};

export default authService;
