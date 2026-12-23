-- Encode a SQL string as one JSON value without SQL/JSON functions (11g XE).
CREATE OR REPLACE FUNCTION tr17_json_string(p_value VARCHAR2)
RETURN VARCHAR2 DETERMINISTIC IS
    l_escaped VARCHAR2(32767);
    c_hex CONSTANT VARCHAR2(16) := '0123456789abcdef';
BEGIN
    IF p_value IS NULL THEN
        RETURN 'null';
    END IF;

    l_escaped := REPLACE(REPLACE(p_value, '\', '\\'), '"', '\"');
    FOR code IN 0..31 LOOP
        l_escaped := REPLACE(l_escaped, CHR(code), '\u00' ||
                             SUBSTR(c_hex, TRUNC(code / 16) + 1, 1) ||
                             SUBSTR(c_hex, MOD(code, 16) + 1, 1));
    END LOOP;
    RETURN '"' || l_escaped || '"';
END;
/
