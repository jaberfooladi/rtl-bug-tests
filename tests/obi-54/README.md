# obi: a store-conditional succeeds although another hart has written to the word

Report: https://github.com/pulp-platform/obi/issues/54

`obi_atop_resolver` handles LR and SC on the OBI bus. A store of another hart between the two has to make the SC fail. The resolver compares full byte
addresses, so a store to the second, third or fourth byte of the word is overlooked: the SC succeeds and writes the old bytes back.

- `tb_byte_store.sv` tries a word, four bytes and two half-words. Four of the seven stores are lost. It is the test of the report.
- `change.diff` compares the addresses of the words. Cores that always send word addresses never see the error.
