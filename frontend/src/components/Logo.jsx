const Logo = ({ className = "h-11 w-11", full = false }) => {
  return (
    <img
      src="/logo.png"
      alt="Eventoza Logo"
      className={`object-contain rounded-xl ${className}`}
    />
  );
};

export default Logo;
