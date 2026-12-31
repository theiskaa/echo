import CryptoKit
import Foundation
import Testing

/// Every fixture file, each held to the bytes it was written as: none goes missing, none is added unseen, and none
/// changes by a byte, the older versions' as much as the current one's, whose messages a Mac of that version still
/// sends. A deliberate change to the wire writes its new fixtures beside these and names them here in the same change.
struct FixtureBytesTests {
  // Each file under Fixtures, by its path there, and the SHA-256 of its bytes.
  private static let digests: [String: String] = [
    "invite/invite-bare.bin": "0ba33aac0ec1d1730c43f0773aca5be910215d8cffdcb7409d8062ec36d63c8d",
    "invite/invite-bare.txt": "5dbf686d495aed136a3268708e0bb4a297323eafa1c7f306b52f9a10ca4a339a",
    "invite/invite-longest.bin": "9a71e7d63682b88b2f14ce4a51fd12bf7c83a12665104a2e21155b53b647dffd",
    "invite/invite-longest.txt": "a1da61f31d8f1ff51419e1b8f904f9b499f6c3e20ea5c5fe38076c641f7c01f2",
    "invite/invite.bin": "24b4994ec61c90a73f8f5ee9905c2aa24181606a9cc3157753063c0a84418f5a",
    "invite/invite.txt": "f443548ecae448f9a9194b3e367160d728864da10098c6eadbfae6bdced9aa7d",
    "v3/control-hello.bin": "2b12a2493abfb60e86b442c5c06c7c8e56a9d3eff16a23e951cd49a812ea46e3",
    "v3/control-welcome.bin": "34ea2b7794e40500f97e6d4c5d6e5a9f799cbe09044c151fccbf5148808b325e",
    "v4/control-action-off.bin": "6b143e0a21890af6d32307bbc0445ace9e2472a7a8ef42bcdb405135661b60b2",
    "v4/control-beat.bin": "cc8432ef4844a1df256eea4e8f196c0370a73c4431b66eaa666d488e3ed11837",
    "v4/control-clipboard.bin": "9e1f4843337023b3ba92c51c15120e8219478f7f9f9e2c986a74f1481b544dd9",
    "v4/control-clock-probe.bin": "daa5cd357034ff5795c0c52aab9ecaccf3a66a272fb17390ad68b07835205684",
    "v4/control-clock-reply.bin": "2f7dfa947ec9bb375009ccfc72505d642c1686da7d0bfb8d72531df1a7d6113f",
    "v4/control-displays.bin": "b2fb0aa51d17c6727fea31d44bd31473bd4a9eb54722e7df866b022f10d7f5bb",
    "v4/control-drag-offered.bin": "0a82fa5faf99f7337f587defc229e3189381fcc4da5a675a3f9e0ee7b6f2219d",
    "v4/control-files-offered.bin": "44eb03aa2583bddeb0d69176169ad5b182e79296dc94a258fa59aee12afadcf3",
    "v4/control-focus-wanted.bin": "6fa4ec6ea20108d0fffabe6d1506492cb66c7bd03983c0ecba577dd4c2972f75",
    "v4/control-focus.bin": "96b6ef2d6dcebd0332d7e34d8837119051bb0ca6806aad270cb660c32287ec53",
    "v4/control-frame-cap.bin": "d3bf8172b7ff46791bdc01b84a7f372bbec94e986a9b58e521363f1fa0f9ae32",
    "v4/control-hello.bin": "54ee298bfc0f281f9bcd2a18be947762141803c0b1f54fd982f50e484db7c734",
    "v4/control-invite-spent.bin": "573aed5d85ec22a031bb0e11cecdd70209171b0f7ced1563e12ecd3629f14870",
    "v4/control-key-frame-request.bin": "bed2c782c42a959f5a36b7b932d6c1d5544a8d2ffa99767ae29624d9d60a008d",
    "v4/control-key-repeat-pace.bin": "a1916df5db36e18139b10eeea01c64cbb9e54b504dff10a3897dca9e0278513f",
    "v4/control-key-repeat-wanted.bin": "ab01575c0604c63ee77d31534a5bcfa20ce66c9df47d6054b822bfd86934f8ec",
    "v4/control-notice.bin": "0db051ef48e7c11d2d4effaaebabef660e69e2347c896850de3d3f5b266c0d21",
    "v4/control-pair-commit.bin": "976b8d3599d0fde73c3c5e6f76672c1c7c5905f14577d3d3fd90825a0b3eba7e",
    "v4/control-pair-invite.bin": "380b6b41333f425eeda247a1ec40dda9989e66978c936b0591d4206b39e9b4af",
    "v4/control-pair-result.bin": "88f07a49fec653bc36651477637e192cf4ae2b5f588aac191d7cd47601446ccd",
    "v4/control-pair-reveal.bin": "c5f95bcda0eb60a037365a184e96a5f08e7f8538b9f5b070f5d188f44a5b4d33",
    "v4/control-pair-value.bin": "77817eebe354d21045761a8c3f1b8ed73971b93ae934195c7bbeb2b89541423a",
    "v4/control-pointer-shape.bin": "43957ec7ac25ed7a9d64f6f6f12b4b5db39a0cf55dbf2da26d475d5ac86db3c2",
    "v4/control-routes.bin": "c4dc70ef3b67ddeab354f427e81a059b739e273d98936be347c6b9de6f5004b8",
    "v4/control-sound-asking.bin": "4d06018dd470dbd3496fa52b75fe67c2e03a4581be5912b670c3d17688c1bd33",
    "v4/control-sound-configured.bin": "973b83bee9781df51b7603c057f861e656f758ab4d362430472f5c77262d8b37",
    "v4/control-sound-ready.bin": "b17ae81b18ba26e34f020256c2c4d06aec7adda484ef5e41c335f43c86543fc9",
    "v4/control-sound-stopped.bin": "6eb8b528359a43b9fc71bc4eb2e4ac3192af9455ae9107e243989877bad9b09e",
    "v4/control-sound-wanted.bin": "e508a6170247d1a77e9df4094612ca9d25878d31a33b4474c6caeaa10f8ebf2f",
    "v4/control-stream-started.bin": "2e4a6d9ca9ac761d9d422b0a7ab6d12cfbd6def0016ccfd8d26370479156dc2c",
    "v4/control-tailnet-macs.bin": "2fef8bb5e31458541ed7b881819d4bb5d03c18f3da10b6bb6c8bb69d5a479674",
    "v4/control-tailnet-wanted.bin": "eb4e8a6314d42941310a2e553f175d421c517e1f5c277b93a815857a4f1a04d8",
    "v4/control-viewport.bin": "59473c0bb1d158a9af746c4a862cf1aec8916b1a3ea8cae366cb5ba44dbae839",
    "v4/control-welcome.bin": "37e2d2eaefe0fb8aae4cbf869acfaa7bab56eb49d67d86f144696130bb95c80f",
    "v4/datagram-sound-packet.bin": "c911a849eb0ddcf33bba863704200747af5c2726da730bfc38e8dc29411c9dfc",
    "v4/datagram-sound-quiet.bin": "31f017f69d9e5ad1984965680484cb01a164b3f645ff17d196b9a5c4523e9c90",
    "v4/file-accept.bin": "89eefc18fa4b815bd1aded2f24eb28885993aa00b6d0171bf5005f9d39aaea10",
    "v4/file-block.bin": "d8fa9438da34733ef1f04561ef5f5a1490812998ace4d67efd2c56040be9e5a4",
    "v4/file-credit.bin": "750a5c9a6048d96168ec00518d5b808adb1d4697655b617cb2abfea7f1e327c2",
    "v4/file-data.bin": "e7e203583dc39dacda2ca7a7075e94a9371ceba9f8ec62908efe87300d2e626d",
    "v4/file-done.bin": "1f8a792ae7c5800a0b0e3aea6ed808bedca2b0a3cc8f7b22c5effbd545f632c2",
    "v4/file-entry-file.bin": "f6b1839599cb212792a7fdd22481f91c3482a15e071ee1b7155d76f8720a1483",
    "v4/file-entry-folder.bin": "3ebf97f9bcbb070589ac59411e51800364cb518ff2bf6635c394c4b595cecaaa",
    "v4/file-entry-link.bin": "afe4fe5f12cb53972223ca15dc2ccbeb5f28cca812b50232ad91e56df5e53f62",
    "v4/file-failed.bin": "c2fcf8f42a11595653f823d2319db12df1a89610eb6693e3e97ae3b20d18a7fd",
    "v4/file-fetch.bin": "315f1337314d7060ce370a6d72c982a50e91501555ce7c474c49d498a3c3de47",
    "v4/file-from.bin": "9cf5c72c1e43a2135333d3de485116b32e86df381d3cd1e4be2dd0f4b0e12c13",
    "v4/file-held.bin": "e7b2ce779e9e4c12920c6d36b842a1f97a3d32e0a445ba7a4148dea7f11a8821",
    "v4/file-landed.bin": "39d7ceb147cd44ec52ba35294c41fc64dc61c34972d9c6ebe617d6ce136b7b75",
    "v4/file-offer-dragged.bin": "fddbabb23857e76a56e99118d31668baa3dc73b188745151f49dc7d9bc3a6eaa",
    "v4/file-offer.bin": "af114078dfaaa2e53946553915cd30d479981bdd5fbdeb5430c7b0c58c8a2f07",
    "v4/file-packed.bin": "18dd25b6a5414ca180c5d25a0317048d817338558664dc9db85e94c56ce43c0e",
    "v4/file-refuse.bin": "5cf0268cbcc70aa31ba3a748323f6c5d3601850e693c84fccfff675eee33522a",
    "v4/file-resume.bin": "dd031850197667e299004200cb4fea7341c10458486de7fafc4d074fed6a1ea9",
    "v4/input-click.bin": "79a61df6cfbe2552bdddc4ce2b65df2b189b6339002aae5322a6c555b79dd97b",
    "v4/input-clipboard.bin": "9e1f4843337023b3ba92c51c15120e8219478f7f9f9e2c986a74f1481b544dd9",
    "v4/input-dragged-out.bin": "043a0631871a3f67ac03c5f8406b69a0dc14bd5b23e55f27a5d4462b0f0a2d23",
    "v4/input-frame-ack.bin": "f0fd869f25b0be33bbcc53dfe477f1d1231f8c7a797ac3c9c22b752af8c90000",
    "v4/input-key.bin": "bee06f6c50e4548204ad0659103d5ea9674b552870cbbf8b0a3c9cec11f1768f",
    "v4/input-let-go.bin": "1f8a792ae7c5800a0b0e3aea6ed808bedca2b0a3cc8f7b22c5effbd545f632c2",
    "v4/input-pointer.bin": "c63571c770b2548efdaf5063da86f5e6a51ce3b534ac51d2e47b733b1af8c004",
    "v4/input-scroll.bin": "06edc2958de59805aee7b78902eb3e53caf7f0d1ba6ff3441c70d2e395109dbb",
    "v4/input-system-action.bin": "2a3273eac8318756c3c7917c696f0719c5995e91a918f27c0d015a56b823e8a6",
    "v4/input-text.bin": "c716a734eeede11afb0e7bde9c893532c28acd0e0c6de7ce63b20b75d2cd3666",
    "v4/video-frame.bin": "63a953e9686e4c84cfada3eb4b1dd5440c3776ba94eaf353b707842cd192967b",
    "v5/control-action-off.bin": "6b143e0a21890af6d32307bbc0445ace9e2472a7a8ef42bcdb405135661b60b2",
    "v5/control-app-icon-wanted.bin": "860f8556a2b2b85e1ba9af34aba30f7766bd71765331a088255a8c869527b232",
    "v5/control-app-icon.bin": "a960e1e6cfe8d8f2e095a840063fcfa251611afd18aacd6f63eafdf49c833e63",
    "v5/control-beat.bin": "cc8432ef4844a1df256eea4e8f196c0370a73c4431b66eaa666d488e3ed11837",
    "v5/control-clipboard.bin": "9e1f4843337023b3ba92c51c15120e8219478f7f9f9e2c986a74f1481b544dd9",
    "v5/control-clock-probe.bin": "daa5cd357034ff5795c0c52aab9ecaccf3a66a272fb17390ad68b07835205684",
    "v5/control-clock-reply.bin": "2f7dfa947ec9bb375009ccfc72505d642c1686da7d0bfb8d72531df1a7d6113f",
    "v5/control-commands.bin": "f2848841b46a25725cd5cd86f02403ab591e2db9b58344ebfc1e867df96fbb74",
    "v5/control-displays.bin": "b2fb0aa51d17c6727fea31d44bd31473bd4a9eb54722e7df866b022f10d7f5bb",
    "v5/control-drag-offered.bin": "0a82fa5faf99f7337f587defc229e3189381fcc4da5a675a3f9e0ee7b6f2219d",
    "v5/control-files-offered.bin": "44eb03aa2583bddeb0d69176169ad5b182e79296dc94a258fa59aee12afadcf3",
    "v5/control-focus-wanted.bin": "6fa4ec6ea20108d0fffabe6d1506492cb66c7bd03983c0ecba577dd4c2972f75",
    "v5/control-focus.bin": "96b6ef2d6dcebd0332d7e34d8837119051bb0ca6806aad270cb660c32287ec53",
    "v5/control-frame-cap.bin": "d3bf8172b7ff46791bdc01b84a7f372bbec94e986a9b58e521363f1fa0f9ae32",
    "v5/control-hello.bin": "d5c61afd32a812ea52f9728cf05ed78bef65e8efaf16d0eea854df0e0b3ace91",
    "v5/control-invite-spent.bin": "573aed5d85ec22a031bb0e11cecdd70209171b0f7ced1563e12ecd3629f14870",
    "v5/control-keeps-sent-files-wanted.bin": "bcf3015d73e616a8e56cd2627133bbe43fce731bbfc159b309e5dd211b08ad5b",
    "v5/control-keeps-sent-files.bin": "020bbdb09abd38db8f616de855ceddd29710e1c2cfa9c2c67a2cf5347b75d125",
    "v5/control-key-frame-request.bin": "bed2c782c42a959f5a36b7b932d6c1d5544a8d2ffa99767ae29624d9d60a008d",
    "v5/control-key-repeat-pace.bin": "a1916df5db36e18139b10eeea01c64cbb9e54b504dff10a3897dca9e0278513f",
    "v5/control-key-repeat-wanted.bin": "ab01575c0604c63ee77d31534a5bcfa20ce66c9df47d6054b822bfd86934f8ec",
    "v5/control-lid.bin": "e562810911f8a7d0f7c8c6d2a8b73485c6437ae20ba90701f031597014abecc9",
    "v5/control-may-unlock.bin": "6a264ffafdd8461e0c04bce9313178ee6a7f8edbb677b9964a0743bf9e81de3a",
    "v5/control-nothing-copied.bin": "c67ecc8d0d30a2841237d47c598717ee639d1d95e9bc7b5bf18fbeed58a31179",
    "v5/control-notice.bin": "0db051ef48e7c11d2d4effaaebabef660e69e2347c896850de3d3f5b266c0d21",
    "v5/control-other-account.bin": "901c52d6a39718c7255e94e33189cbeb41f2fa9795279076becd667899684c17",
    "v5/control-pair-commit.bin": "976b8d3599d0fde73c3c5e6f76672c1c7c5905f14577d3d3fd90825a0b3eba7e",
    "v5/control-pair-invite.bin": "380b6b41333f425eeda247a1ec40dda9989e66978c936b0591d4206b39e9b4af",
    "v5/control-pair-result.bin": "88f07a49fec653bc36651477637e192cf4ae2b5f588aac191d7cd47601446ccd",
    "v5/control-pair-reveal.bin": "c5f95bcda0eb60a037365a184e96a5f08e7f8538b9f5b070f5d188f44a5b4d33",
    "v5/control-pair-value.bin": "77817eebe354d21045761a8c3f1b8ed73971b93ae934195c7bbeb2b89541423a",
    "v5/control-pointer-shape.bin": "43957ec7ac25ed7a9d64f6f6f12b4b5db39a0cf55dbf2da26d475d5ac86db3c2",
    "v5/control-routes.bin": "c4dc70ef3b67ddeab354f427e81a059b739e273d98936be347c6b9de6f5004b8",
    "v5/control-sound-asking.bin": "4d06018dd470dbd3496fa52b75fe67c2e03a4581be5912b670c3d17688c1bd33",
    "v5/control-sound-configured.bin": "973b83bee9781df51b7603c057f861e656f758ab4d362430472f5c77262d8b37",
    "v5/control-sound-ready.bin": "b17ae81b18ba26e34f020256c2c4d06aec7adda484ef5e41c335f43c86543fc9",
    "v5/control-sound-stopped.bin": "6eb8b528359a43b9fc71bc4eb2e4ac3192af9455ae9107e243989877bad9b09e",
    "v5/control-sound-wanted.bin": "e508a6170247d1a77e9df4094612ca9d25878d31a33b4474c6caeaa10f8ebf2f",
    "v5/control-stream-started.bin": "eb8c790cd9b970df05f19c0b9fe703870bfe5228e2cbc15b3a58e225a90aa9f7",
    "v5/control-tailnet-macs.bin": "2fef8bb5e31458541ed7b881819d4bb5d03c18f3da10b6bb6c8bb69d5a479674",
    "v5/control-tailnet-wanted.bin": "eb4e8a6314d42941310a2e553f175d421c517e1f5c277b93a815857a4f1a04d8",
    "v5/control-thing-not-opened.bin": "c652ada94685681648033b2faeee8e2aaac86e0a9c190c5efb3330b0b4db4941",
    "v5/control-things-wanted.bin": "3617dc2faf5d2562a1e3772bea3557a86a024cbc524c7c7cb5a2fee2db3dd114",
    "v5/control-things.bin": "ecdb44e6e73d60d79ff95f6311882255735a41e972fa4928577daf51ada3ff3b",
    "v5/control-types-late.bin": "49a0dc068c3f117aefdc842d3d358153f677f04c6dabc9c91b09d452fef27b66",
    "v5/control-viewport.bin": "8091190cecddc6534035eb518ff89de52d1e2fb8e83ce4ef7d1dd3aa87257fde",
    "v5/control-welcome.bin": "e1c419ef61f5d1643f023748b12c63acf38ef353aaa8c4f2d3f88bdeefb51335",
    "v5/control-window-picture-wanted.bin": "0ac00b5c4e8186c2b568a8e452cb737f503280e58e96f730f7de506d7717524b",
    "v5/control-window-picture.bin": "43ef6bed8535f274d66117dc79119b37c6a84db4cb8604f8116c6d79acb6a25a",
    "v5/control-window-placed.bin": "6fa7e00d3acc1b5a1c71649e868d9637b19d1fe05ab1752ec77bf3ace73a2aed",
    "v5/datagram-sound-packet.bin": "c911a849eb0ddcf33bba863704200747af5c2726da730bfc38e8dc29411c9dfc",
    "v5/datagram-sound-quiet.bin": "31f017f69d9e5ad1984965680484cb01a164b3f645ff17d196b9a5c4523e9c90",
    "v5/file-accept.bin": "89eefc18fa4b815bd1aded2f24eb28885993aa00b6d0171bf5005f9d39aaea10",
    "v5/file-block.bin": "d8fa9438da34733ef1f04561ef5f5a1490812998ace4d67efd2c56040be9e5a4",
    "v5/file-credit.bin": "750a5c9a6048d96168ec00518d5b808adb1d4697655b617cb2abfea7f1e327c2",
    "v5/file-data.bin": "e7e203583dc39dacda2ca7a7075e94a9371ceba9f8ec62908efe87300d2e626d",
    "v5/file-done.bin": "1f8a792ae7c5800a0b0e3aea6ed808bedca2b0a3cc8f7b22c5effbd545f632c2",
    "v5/file-entry-file.bin": "f6b1839599cb212792a7fdd22481f91c3482a15e071ee1b7155d76f8720a1483",
    "v5/file-entry-folder.bin": "3ebf97f9bcbb070589ac59411e51800364cb518ff2bf6635c394c4b595cecaaa",
    "v5/file-entry-link.bin": "afe4fe5f12cb53972223ca15dc2ccbeb5f28cca812b50232ad91e56df5e53f62",
    "v5/file-failed.bin": "c2fcf8f42a11595653f823d2319db12df1a89610eb6693e3e97ae3b20d18a7fd",
    "v5/file-fetch.bin": "315f1337314d7060ce370a6d72c982a50e91501555ce7c474c49d498a3c3de47",
    "v5/file-from.bin": "9cf5c72c1e43a2135333d3de485116b32e86df381d3cd1e4be2dd0f4b0e12c13",
    "v5/file-held.bin": "e7b2ce779e9e4c12920c6d36b842a1f97a3d32e0a445ba7a4148dea7f11a8821",
    "v5/file-landed.bin": "39d7ceb147cd44ec52ba35294c41fc64dc61c34972d9c6ebe617d6ce136b7b75",
    "v5/file-offer-dragged.bin": "fddbabb23857e76a56e99118d31668baa3dc73b188745151f49dc7d9bc3a6eaa",
    "v5/file-offer-kept.bin": "5f0efd3d0d5db476229c0551619b757034fb6c10f5a96c6d2c16ec910fc7e889",
    "v5/file-offer.bin": "af114078dfaaa2e53946553915cd30d479981bdd5fbdeb5430c7b0c58c8a2f07",
    "v5/file-packed.bin": "18dd25b6a5414ca180c5d25a0317048d817338558664dc9db85e94c56ce43c0e",
    "v5/file-refuse.bin": "5cf0268cbcc70aa31ba3a748323f6c5d3601850e693c84fccfff675eee33522a",
    "v5/file-resume.bin": "dd031850197667e299004200cb4fea7341c10458486de7fafc4d074fed6a1ea9",
    "v5/input-click.bin": "9373493806f41e43fa1b88323a3ced84778dfd41ee47129bfb328f2242272bda",
    "v5/input-clipboard.bin": "9e1f4843337023b3ba92c51c15120e8219478f7f9f9e2c986a74f1481b544dd9",
    "v5/input-dragged-out.bin": "043a0631871a3f67ac03c5f8406b69a0dc14bd5b23e55f27a5d4462b0f0a2d23",
    "v5/input-frame-ack.bin": "f0fd869f25b0be33bbcc53dfe477f1d1231f8c7a797ac3c9c22b752af8c90000",
    "v5/input-key.bin": "bee06f6c50e4548204ad0659103d5ea9674b552870cbbf8b0a3c9cec11f1768f",
    "v5/input-let-go.bin": "1f8a792ae7c5800a0b0e3aea6ed808bedca2b0a3cc8f7b22c5effbd545f632c2",
    "v5/input-open-thing.bin": "0dd6e86b4a6681a88aa7a5615dac77674fc6a6b84ade729ce385f83e0a584725",
    "v5/input-paste.bin": "22ed3fef101b11aa4f37e8f9a7b5c64622442fd399100facf4e7907b5802b129",
    "v5/input-pointer.bin": "5a9fa0c65c6883bdd3f47464ba94387fb1bc9d3ae7cdc235194afa4f1b40a564",
    "v5/input-scroll.bin": "bc87d3452a88c3a337e4ddae0509288a4cb7f5b9debf08475f59bd8fe893c0e6",
    "v5/input-system-action.bin": "2a3273eac8318756c3c7917c696f0719c5995e91a918f27c0d015a56b823e8a6",
    "v5/input-text.bin": "c716a734eeede11afb0e7bde9c893532c28acd0e0c6de7ce63b20b75d2cd3666",
    "v5/input-unlock.bin": "5cb5bc4bd3f329fc5748af41678214a3ee2e27dc6bad49317fc28d0d21d2268e",
    "v5/video-frame.bin": "63a953e9686e4c84cfada3eb4b1dd5440c3776ba94eaf353b707842cd192967b",
  ]

  private static var fixtures: URL {
    get throws {
      try #require(Bundle.module.resourceURL)
        .appending(path: "Fixtures", directoryHint: .isDirectory)
    }
  }

  @Test("the fixture folders hold exactly the files named here, none missing and none added")
  func everyFile() throws {
    let root = try Self.fixtures
    let names = try FileManager.default.subpathsOfDirectory(atPath: root.path(percentEncoded: false))
      .filter { !root.appending(path: $0, directoryHint: .checkFileSystem).hasDirectoryPath }
    #expect(Set(names) == Set(Self.digests.keys))
  }

  @Test("every fixture is still exactly the bytes it was written as", arguments: digests.keys.sorted())
  func unchanged(_ name: String) throws {
    let bytes = try Data(contentsOf: try Self.fixtures.appending(path: name))
    let digest = SHA256.hash(data: bytes)
      .map { String(format: "%02x", $0) }
      .joined()
    #expect(digest == Self.digests[name])
  }

  @Test("no two samples share a name, so each fixture is written from one sample")
  func samplesNamedOnce() {
    let names = Sample.all.map(\.name)
    #expect(Set(names).count == names.count)
  }
}
