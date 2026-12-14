const Logo = ({ className = "h-12 w-12", full = false }) => {
  return (
    <img
      src="/logo.png"
      alt="Eventoza Logo"
      loading="eager"
      decoding="sync"
      style={{ imageRendering: "high-quality" }}
      className={`object-contain rounded-xl ${className}`}
    />
  );
};

export default Logo;
